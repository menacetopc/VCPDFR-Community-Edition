-- VCPDFR: the door for other mods. They can read what the officer is doing, hear about it, and add calls of their own.
--   vise.exports  vcpdfr.version, state, health, notify, setting, register_callout, remove_callout, request_callout, register_action, career, mdt, mdt_message
--   vise.events   vcpdfr.action, vcpdfr.duty, vcpdfr.call, vcpdfr.stop, vcpdfr.arrest, vcpdfr.custody, vcpdfr.ready, vcpdfr.search, vcpdfr.evidence, vcpdfr.department, vcpdfr.mdt.report
-- Everything is described with examples in docs/API.md; change both together. The number below grows when something is
-- added, its first part when something old stops working.
-- Functions called by another mod only note what to do: V.update_api does it on our own tick.
return function(M: any)
    local C: any, V: any, log = M.C, M.V, M.log

    C.API_VERSION = "1.3"
    C.API_LOOK_S = 0.25 -- how often the state is compared for the events
    C.API_CALLOUTS = 64 -- of other mods together
    C.API_NOTICES = 4 -- waiting at the same time

    -- What a call of another mod may say, and of which type. The meaning is the one of missions/calls.luau.
    local FIELDS: { [string]: string } = {
        title = "string", brief = "string", weight = "number", flee = "number", moods = "table", warrant = "number",
        contraband = "number", stolen = "boolean", dui = "boolean", violation = "boolean", start_pursuit = "boolean",
        record = "table", far = "boolean", places = "table", require_place = "boolean", shootout = "table",
        high_risk = "boolean", weapons = "table", day = "number", night = "number", twists = "table", scene = "string",
        on_foot = "boolean", crime = "string", drunk = "boolean", carry_item = "table", arrest_chance = "number",
    }
    local PLACES = { gas = true, shop = true, bank = true, bar = true, auto = true, gym = true }
    local CRIMES = { theft = true, drunk = true, disturbance = true, suspicious = true }
    local CHANCES = { "flee", "warrant", "contraband", "arrest_chance" }

    -- a list 1..n of at most `most` entries, each accepted by `ok`
    local function list(value: any, most: number, ok: (any) -> boolean): boolean
        local n = 0
        for _ in value do n += 1 end
        if n == 0 or n > most or n ~= #value then return false end
        for _, entry in value do
            if not ok(entry) then return false end
        end
        return true
    end

    -- nil = fine, else what is wrong, in words for the author of the other mod
    local function problem(id: any, call: any): string?
        if type(id) ~= "string" or string.match(id, "^[a-z0-9_]+%.[a-z0-9_]+$") == nil or #id > 64 then
            return "the id must look like \"mymod.robbery\" (small letters, digits, _)"
        end
        if type(call) ~= "table" then return "the second argument must be a table" end
        for key, value in call do
            local want = FIELDS[key]
            if want == nil then return "unknown field '" .. tostring(key) .. "'" end
            if type(value) ~= want then return "'" .. key .. "' must be a " .. want end
            if want == "number" and (value ~= value or value < 0 or value > 100) then return "'" .. key .. "' is out of range" end
        end
        for _, key in { "title", "brief" } do
            local text = call[key]
            if text == nil or #text < 3 or #text > (if key == "title" then 60 else 240) then
                return "'" .. key .. "' is missing, too short or too long"
            end
        end
        for _, key in CHANCES do
            if call[key] ~= nil and call[key] > 1 then return "'" .. key .. "' is a chance from 0 to 1" end
        end
        for _, mood in call.moods or {} do
            if type(mood) ~= "number" or not (mood >= 0 and mood <= 1) then return "'moods' holds chances from 0 to 1" end
        end
        if call.places ~= nil and not list(call.places, 6, function(p) return PLACES[p] == true end) then
            return "'places' may hold gas, shop, bank, bar, auto, gym"
        end
        if call.require_place and call.places == nil then return "'require_place' needs 'places'" end
        if call.scene ~= nil and call.scene ~= "accident" then return "'scene' can only be \"accident\"" end
        if call.crime ~= nil and not CRIMES[call.crime] then return "'crime' may be theft, drunk, disturbance, suspicious" end
        if call.crime ~= nil and not call.on_foot then return "'crime' needs 'on_foot'" end
        if call.shootout ~= nil then
            local teams = call.shootout
            if not list(teams, 2, function(n) return type(n) == "number" and n % 1 == 0 and n >= 0 and n <= 6 end) or #teams ~= 2 or teams[1] < 1 then
                return "'shootout' is { 1 to 6 suspects, 0 to 6 in a second gang }"
            end
            if not call.require_place then return "'shootout' needs 'places' and 'require_place'" end
        end
        if call.weapons ~= nil and not list(call.weapons, 12, function(w) return type(w) == "string" and (C.NATIVE_WEAPONS or {})[w] ~= nil end) then
            return "'weapons' may hold pistol, smg, shotgun, knife, rifle, baton, taser"
        end
        if call.carry_item ~= nil and type(call.carry_item.text) ~= "string" then return "'carry_item' needs a 'text'" end
        if call.twists ~= nil and not list(call.twists, 6, function(t) return type(t) == "table" and type(t.chance) == "number" and type(t.text) == "string" end) then
            return "each entry of 'twists' needs 'chance' and 'text'"
        end
        return nil
    end

    local function find(catalogue: { any }, id: string): number?
        for i, kind in catalogue do
            if kind.id == id then return i end
        end
        return nil
    end

    local mine: { [string]: boolean } = {} -- the calls of other mods
    local count = 0
    local todo: { () -> () } = {}

    -- the lists the dispatcher, the radio and SWAT duty read; on our tick, so none of them is walking through one
    local function put(id: string, call: any)
        for _, catalogue in { C.CALLOUTS, C.SWAT_CALLOUTS } do
            local at = find(catalogue, id)
            if at ~= nil then table.remove(catalogue, at) end
        end
        if call == nil then return end
        table.insert(C.CALLOUTS, call)
        if call.high_risk or call.shootout ~= nil then table.insert(C.SWAT_CALLOUTS, call) end
    end

    local function register(id: any, call: any): (boolean, string?)
        local wrong = problem(id, call)
        if wrong == nil and not mine[id] and count >= C.API_CALLOUTS then wrong = "too many calls from other mods" end
        if wrong ~= nil then
            log("api: call " .. tostring(id) .. " refused: " .. wrong)
            return false, wrong
        end
        if not mine[id] then
            mine[id], count = true, count + 1
        end
        local copy = table.clone(call)
        copy.id = id
        table.insert(todo, function() put(id, copy) end)
        log("api: call " .. id .. " added")
        return true, nil
    end

    V.add_callout = register -- modules of the player (technique/custom.luau)

    local function remove(id: any): boolean
        if type(id) ~= "string" or not mine[id] then return false end
        mine[id], count = nil, count - 1
        table.insert(todo, function() put(id, nil) end)
        log("api: call " .. id .. " removed")
        return true
    end

    -- What the officer is doing, in one word.
    local function activity(): string
        local s = M.stop()
        if s ~= nil then
            return if s.stage == "pursuit" or s.stage == "foot_chase" then "pursuit" else "stop"
        end
        if V.shootout ~= nil then return "shootout" end
        if V.scene ~= nil then return "scene" end
        if V.callout ~= nil then return "callout" end -- of a plugin
        if V.respond ~= nil or V.search ~= nil or V.sp ~= nil then return "responding" end
        if M.offer() ~= nil then return "offer" end
        return "patrol"
    end

    -- the call the officer is on or is offered
    local function current(): any
        local s = M.stop()
        return (s ~= nil and s.kind) or (V.shootout and V.shootout.kind) or (V.scene and V.scene.kind)
            or (V.callout and V.callout.kind)
            or (V.respond and V.respond.kind) or M.offer()
    end

    local function state(): any
        local duty = M.on_duty()
        local kind = if duty then current() else nil
        return {
            duty = if V.mil_on then "military" elseif not duty then "off" elseif V.duty_mode == "swat" then "swat" else "patrol",
            activity = if duty then activity() else "none",
            call = if kind ~= nil then kind.id else nil,
            call_title = if kind ~= nil then kind.title else nil,
            rank = M.rank(), xp = M.xp(), money = V.pay, reputation = V.rep,
            prisoners = #M.prisoners(),
            department = if V.department ~= nil then V.department.id else nil, department_name = if V.department ~= nil then V.department.name else nil,
        }
    end

    V.api_state = state -- radio/mdt.luau

    -- ---------------------------------------------------------------------
    -- Self check: which parts answer. "wait" for the first seconds, then "missing".
    -- ---------------------------------------------------------------------
    C.HEALTH_WAIT_S = 20
    local age = 0.0
    local seen: { [string]: string } = {} -- part -> version or "ok"
    vise.events.on("vcpdfr.core.pong", function() seen.core = "ok" end)
    vise.events.on("vcpdfr.ui.pong", function() seen.ui = "ok" end)
    vise.events.on("vcpdfr.gear.pong", function(p: any)
        seen.gear = if type(p) == "table" and p.game == false then "wrong game version" else "ok"
    end)

    local function health(): any
        local parts = {}
        for _, name in { "core", "gear", "ui" } do
            parts[name] = seen[name] or (if age < C.HEALTH_WAIT_S then "wait" else "missing")
        end
        local ok, info = pcall((vise :: any).version)
        return { version = C.MOD_VERSION, api = C.API_VERSION, vise = if ok and type(info) == "table" then tostring(info.version or "?") else "?", callouts = #C.CALLOUTS,
            foreign_callouts = count, core = parts.core, gear = parts.gear, ui = parts.ui }
    end
    V.health = health

    -- ---------------------------------------------------------------------
    -- Functions for other mods
    -- ---------------------------------------------------------------------
    local notices = 0
    local actions: { [string]: boolean } = {}
    local functions: { [string]: (...any) -> ...any } = {
        version = function() return C.API_VERSION end,
        state = state,
        health = health,
        register_callout = register,
        -- a row on the radio page "Extensions"; choosing it sends vcpdfr.action { id }
        register_action = function(id: any, title: any, text: any)
            if type(id) ~= "string" or string.match(id, "^[a-z0-9_]+%.[a-z0-9_]+$") == nil or type(title) ~= "string" or actions[id] then return false end
            actions[id] = V.add_action({ title = title, text = text, action = function() vise.events.emit("vcpdfr.action", { id = id }) end })
            return actions[id]
        end,
        setting = function(name: any) -- numbers, words and yes/no only
            local value = if type(name) == "string" then C[name] else nil
            return if type(value) == "table" or type(value) == "function" then nil else value
        end,
        remove_callout = remove,
        career = function() return if V.career_card ~= nil then V.career_card() else nil end,
        -- the police computer in the browser
        mdt = function()
            local m = V.mdt
            return { running = m ~= nil and m.url ~= nil, url = if m ~= nil then m.url else nil, watched = m ~= nil and m.watched == true }
        end,
        mdt_message = function(title: any, text: any)
            if type(title) ~= "string" or type(text) ~= "string" or V.mdt_message == nil then return false end
            table.insert(todo, function() V.mdt_message(title, text) end)
            return true
        end,
        -- the call starts as if the player had picked it in the radio; false when that is not possible now
        request_callout = function(id: any)
            local free = M.on_duty() and not V.mil_on and activity() == "patrol"
            if type(id) ~= "string" or not free or (find(C.CALLOUTS, id) == nil and not mine[id]) then return false end
            table.insert(todo, function() V.test = { kind = id, label = id, dispatch = true } end)
            return true
        end,
        notify = function(title: any, text: any, seconds: any)
            if type(title) ~= "string" or type(text) ~= "string" or notices >= C.API_NOTICES then return false end
            notices += 1
            table.insert(todo, function()
                notices -= 1
                M.hint(string.sub(title, 1, 40), string.sub(text, 1, 240), math.clamp(tonumber(seconds) or 5, 2, 15))
            end)
            return true
        end,
    }
    local exports = (vise :: any).exports
    if type(exports) == "table" and type(exports.provide) == "function" then
        for name, fn in functions do
            local ok, err = pcall(exports.provide, "vcpdfr." .. name, fn)
            if not ok then log("api: " .. name .. " not offered: " .. tostring(err)) end
        end
    end

    -- ---------------------------------------------------------------------
    -- Events for other mods: the state is compared a few times a second, so no part of the mod has to report anything
    -- ---------------------------------------------------------------------
    local last: any = nil
    local function look()
        local s = M.stop()
        local now: any = state()
        now.stage = if s ~= nil then s.stage else nil
        now.name = if s ~= nil and s.record ~= nil then s.record.name else nil
        now.cuffed = s ~= nil and s.cuffed == true
        local was = last
        last = now
        if was == nil then return end
        local emit = vise.events.emit
        if now.duty ~= was.duty then emit("vcpdfr.duty", { duty = now.duty, before = was.duty }) end
        if now.activity ~= was.activity or now.call ~= was.call then
            emit("vcpdfr.call", { activity = now.activity, before = was.activity, call = now.call, title = now.call_title })
        end
        if now.stage ~= was.stage then emit("vcpdfr.stop", { stage = now.stage or "over", before = was.stage, name = now.name or was.name }) end
        if now.cuffed and not was.cuffed then emit("vcpdfr.arrest", { name = now.name, call = now.call }) end
        if now.prisoners ~= was.prisoners then emit("vcpdfr.custody", { prisoners = now.prisoners, before = was.prisoners }) end
    end

    local wait_look, told = 0.0, false
    function V.update_api(dt: number)
        for i = 1, math.min(#todo, 8) do
            (table.remove(todo, 1) :: () -> ())()
        end
        age += dt
        if not told then
            if age < 1 and age + dt >= 1 then vise.events.emit("vcpdfr.core.ping") end
            local h = health()
            if h.core ~= "wait" and h.gear ~= "wait" and h.ui ~= "wait" then
                told = true
                log(string.format("health: mod %s, api %s, VISE %s, core %s, gear %s, ui %s, %d calls (%d from other mods)",
                    tostring(h.version), h.api, h.vise, h.core, h.gear, h.ui, h.callouts, h.foreign_callouts))
                vise.events.emit("vcpdfr.ready", h)
            end
        end
        wait_look += dt
        if wait_look >= C.API_LOOK_S then
            wait_look = 0.0
            look()
        end
    end
end
