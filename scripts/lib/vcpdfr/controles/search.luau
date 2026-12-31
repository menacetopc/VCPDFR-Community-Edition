-- VCPDFR: searching people, bodies and cars. While on duty it takes the place of the game's looting on Y.
--   on foot next to a body         Y searches it (keyboard: the stop key)
--   next to a passer-by            Y stops and searches them
--   next to a person we stopped    hold Y; a tap still talks
--   a car                          from the radio, part by part (controles/interactions.luau)
-- The finds appear one after the other as pictures at the bottom of the screen, above each whether it is illegal.
-- Nothing changes hands: the officer finds what the record says (r.carry, r.contraband), everyday things only fill it up.
-- Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.
local Items = require("vcpdfr/controles/items")

return function(M: any)
    local C: any, V: any = M.C, M.V
    local call, log, hint, valid, dist_between, vehicle_of, is_dead = M.call, M.log, M.hint, M.valid, M.dist_between, M.vehicle_of, M.is_dead

    C.SEARCH_BODY_M = 2.4
    C.SEARCH_PERSON_M = 1.8 -- a passer-by: only right in front of the officer
    C.SEARCH_STOP_M = 2.6
    C.SEARCH_LEAVE_M = 4.0 -- further away the search ends
    C.SEARCH_HOLD_S = 0.35 -- Y held this long searches, shorter talks
    C.SEARCH_LOOK_S = 0.25 -- how often the people around are looked at
    C.SEARCH_START_S, C.SEARCH_ITEM_S = 1.0, 0.8 -- until the first find, then per find
    C.FINDS_KEEP_S = 9 -- the finds stay on the screen after the search
    C.PERSON_STOP = { id = "self", title = "Controle citoyen", on_foot = true, warrant = 0.06, contraband = 0.2 }
    C.BODY = { id = "self", title = "Fouille", on_foot = true, warrant = 0.15, contraband = 0.35 }
    -- The game's own looting. Its actions are named by joaat like the others we use (INPUT_ENTER is 0xCEFD9220):
    -- INPUT_LOOT, LOOT2, LOOT3, LOOT_ALL, LOOT_AMMO, LOOT_ALIVE_COMPONENT
    C.LOOT_CONTROLS = { 0x41AC83D1, 0x399C6619, 0x27D1C284, 0xB99A093F, 0xC23D7B9E, 0xFF8109D8 }
    -- What else sits on Y: INPUT_ENTER, INPUT_CONTEXT, INPUT_CONTEXT_Y. Only taken away while Y means "search".
    C.LOOT_SHARED = { 0xCEFD9220, 0xB73BCA77, 0xD51B784F }
    C.SEARCH_SCENARIO = 0xA23C560A -- the officer rummages, as at a car

    V.finds = nil -- the search on the screen: { title, name, items, t, work, done, s, target, far, finish }
    V.search_near = nil -- { kind = "body" | "person" | "stop", ped, s }

    -- ---------------------------------------------------------------------
    -- What is found
    -- ---------------------------------------------------------------------
    -- arrest = a reason to arrest; a ticket only where the fine catalogues know one (C.OFFENSES, C.FOOT_OFFENSES)
    local function status(item: any, car: boolean, on_foot: boolean): string
        if item.arrest then return "illegal" end
        return if car or on_foot then "fine" else "legal"
    end

    local function some(pool: { string }, count: number): { string }
        local left, out = table.clone(pool), {}
        for _ = 1, count do
            table.insert(out, table.remove(left, 1 + math.floor(M.rand() * #left)) :: string)
        end
        return out
    end

    -- everyday things plus the one find; `known` keeps them the same when the search is repeated
    local function finds_of(known: { string }, find: any, car: boolean, on_foot: boolean): { any }
        local list: { any } = {}
        for _, id in known do
            table.insert(list, { id = id, name = Items.NAMES[id], status = "legal" })
        end
        if find ~= nil then
            local id = Items.id_of(find.text)
            -- without a picture of its own the text says what it is
            local entry = { id = id, name = if id == "evidence" then find.text else Items.NAMES[id], status = status(find, car, on_foot) }
            table.insert(list, if #list == 0 then 1 else 2 + math.floor(M.rand() * #list), entry) -- never the first one
        end
        for i, entry in list do
            entry.at = C.SEARCH_START_S + (i - 1) * C.SEARCH_ITEM_S
        end
        return list
    end

    local function person_finds(r: any, on_foot: boolean): { any }
        if type(r.pockets) ~= "table" then
            r.pockets = some(Items.POCKETS, 2 + math.floor(M.rand() * 3))
        end
        return finds_of(r.pockets, r.carry, false, on_foot)
    end

    function V.car_finds(r: any, area: string): { any }
        r.car_things = r.car_things or {}
        if r.car_things[area] == nil then
            r.car_things[area] = some(Items.CAR, math.floor(M.rand() * 3))
        end
        return finds_of(r.car_things[area], if r.spot == area then r.contraband else nil, true, false)
    end

    -- ---------------------------------------------------------------------
    -- The search itself
    -- ---------------------------------------------------------------------
    local function face(me: string, target: string)
        local x, y = M.pos(me)
        local tx, ty = M.pos(target)
        if x ~= nil and tx ~= nil then
            call("ENTITY::SET_ENTITY_HEADING", "h,f32->", me, math.atan2(-(tx - x), (ty :: number) - (y :: number))) -- radians
        end
    end

    function V.searching_now(): boolean
        return V.finds ~= nil and not V.finds.done
    end

    -- o: title, name, items, target (who or what must stay in reach), far (metres), s (its stop), finish()
    function V.begin_finds(me: string, o: any): boolean
        if V.searching_now() then return false end
        o.t, o.done = 0, false
        o.work = C.SEARCH_START_S + math.max(1, #o.items) * C.SEARCH_ITEM_S
        V.finds = o
        V.radio_away = true -- both hands are needed
        face(me, o.target)
        V.ai("search", "TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->", me, C.SEARCH_SCENARIO,
            math.floor(o.work * 1000), true, 0, 0.0, false)
        log("search: " .. o.title .. ", " .. #o.items .. " things")
        return true
    end

    -- why = nil: silently
    function V.cancel_finds(why: string?)
        if V.finds == nil then return end
        local open = not V.finds.done
        V.finds = nil
        if open then
            local me = M.player_ped()
            if me ~= nil then call("TASK::CLEAR_PED_TASKS", "h,b->", me, true) end
            if why ~= nil then hint("RECHERCHE", why, 4) end
        end
    end

    local function count(items: { any }, what: string): number
        local n = 0
        for _, entry in items do
            if entry.status == what then n += 1 end
        end
        return n
    end

    -- the line under the pictures
    local function verdict(f: any): (string, string)
        if count(f.items, "illegal") > 0 then return "Objet illegal trouve : arrestation justifiee", "illegal" end
        if count(f.items, "fine") > 0 then return "Infraction constatee : contravention possible", "fine" end
        return "Rien d'illegal", "legal"
    end
    V.finds_verdict = verdict

    local function broken_off(f: any, me: string): boolean
        local s = f.s
        return is_dead(me) or vehicle_of(me) ~= nil or not valid(f.target) or dist_between(me, f.target) > f.far
            or (s ~= nil and (M.stop() ~= s or s.stage ~= "stopped" or s.armed ~= nil))
    end

    local function update_finds(me: string, dt: number)
        local f = V.finds
        if f == nil then return end
        f.t += dt
        if not f.done then
            if broken_off(f, me) then
                V.cancel_finds("Fouille interrompue.")
            elseif f.t >= f.work then
                f.done = true
                call("TASK::CLEAR_PED_TASKS", "h,b->", me, true)
                f.finish()
                local names, ids = {}, {}
                for _, entry in f.items do
                    table.insert(names, entry.id .. "=" .. entry.status)
                    table.insert(ids, entry.id)
                end
                vise.events.emit("vcpdfr.search", { name = f.name, items = table.concat(ids, " "), result = select(2, verdict(f)) }) -- docs/API.md
                log("search done: " .. (if #names > 0 then table.concat(names, ", ") else "nothing"))
            end
        elseif f.t >= f.work + C.FINDS_KEEP_S or (f.s ~= nil and M.stop() ~= f.s and f.t < f.work + C.FINDS_KEEP_S - 2) then
            -- the stop is over: two more seconds to read
            if f.t >= f.work + C.FINDS_KEEP_S then V.finds = nil else f.t = f.work + C.FINDS_KEEP_S - 2 end
        end
    end

    function V.search_person(me: string, s: any): boolean
        local r = s.record
        if vehicle_of(s.driver) ~= nil then
            hint("RECHERCHE", "Faites sortir le conducteur d'abord.", 4)
            return false
        end
        if vehicle_of(me) ~= nil or dist_between(me, s.driver) > C.SEARCH_STOP_M + 0.6 then
            hint("RECHERCHE", "Approchez-vous de la personne.", 4)
            return false
        end
        return V.begin_finds(me, { title = "FOUILLE", name = r.name, items = person_finds(r, s.foot == true), target = s.driver,
            far = C.SEARCH_LEAVE_M, s = s, finish = function() r.frisked = true end })
    end

    -- the radio's line "Palper"
    function V.frisk(_r: any)
        local me, s = M.player_ped(), M.stop()
        if me ~= nil and s ~= nil then V.search_person(me, s) end
    end

    -- ---------------------------------------------------------------------
    -- Who is in reach
    -- ---------------------------------------------------------------------
    local searched: { [string]: boolean } = {} -- bodies, once
    local people: { [string]: any } = {} -- the persons of our stops: a body keeps its record
    local people_n = 0

    local function human(h: string): boolean
        local ok, model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
        return not (ok and type(model) == "string" and C.ANIMAL_MODELS ~= nil and C.ANIMAL_MODELS[string.upper(string.sub(model, 3))])
    end

    local function in_front(me: string, h: string): boolean
        local x, y = M.pos(me)
        local hx, hy = M.pos(h)
        local ok, fx, fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", me)
        if x == nil or hx == nil or not ok or type(fx) ~= "number" then return false end
        local dx, dy = (hx :: number) - x, (hy :: number) - (y :: number)
        local d = math.sqrt(dx * dx + dy * dy)
        return d < 0.3 or (dx * fx + dy * fy) / d > 0.7
    end

    local function look(me: string): any
        if vehicle_of(me) ~= nil or V.searching_now() then return nil end
        local s = M.stop()
        if s ~= nil and people[s.driver] == nil then
            if people_n >= 40 then people, people_n = {}, 0 end
            people[s.driver], people_n = s.record, people_n + 1
        end
        if s ~= nil and s.stage == "stopped" and s.armed == nil and valid(s.driver) and vehicle_of(s.driver) == nil
            and not s.record.frisked and dist_between(me, s.driver) <= C.SEARCH_STOP_M then
            return { kind = "stop", ped = s.driver, s = s }
        end
        if V.talk_ready then return nil end -- Y talks here
        local around = V.nearby_peds(me)
        for h in people do table.insert(around, h) end -- in case the game leaves the dead out
        local best, best_d = nil, math.huge
        for _, h in around do
            if h ~= me and valid(h) then
                local d = dist_between(me, h)
                if d < best_d and d <= C.SEARCH_BODY_M then
                    local down = is_dead(h)
                    local ok = if down then not searched[h]
                        else s == nil and M.free() and d <= C.SEARCH_PERSON_M and in_front(me, h)
                    if ok and vehicle_of(h) == nil and human(h) and not M.is_cop_quiet(h) and not M.taken(h)
                        and not (V.car_first ~= nil and V.car_first(me, d)) then
                        best, best_d = { kind = if down then "body" else "person", ped = h }, d
                    end
                end
            end
        end
        return best
    end

    function V.search_begin(me: string): boolean
        local near = V.search_near
        if near == nil or not valid(near.ped) then return false end
        V.search_near = nil
        if near.kind == "body" then
            local r = people[near.ped] or V.record_for(near.ped, C.BODY, false)
            return V.begin_finds(me, { title = "FOUILLE", name = r.name, items = person_finds(r, true), target = near.ped,
                far = C.SEARCH_LEAVE_M, finish = function()
                    searched[near.ped], r.frisked = true, true
                end })
        elseif near.kind == "person" then
            local s = V.stop_person(me, near.ped, C.PERSON_STOP)
            return s ~= nil and V.search_person(me, s)
        end
        return near.s == M.stop() and V.search_person(me, near.s)
    end

    -- ---------------------------------------------------------------------
    -- Y: "talk", "search" or nothing. Next to a stopped person the length of the press decides.
    -- ---------------------------------------------------------------------
    local clock = 0.0 -- seconds of the ticks on duty
    local down_at: number? = nil
    local asked = -math.huge
    function V.y_button(): string?
        local now = clock
        if now - asked > 0.3 then down_at = nil end -- a menu was open in between
        asked = now
        if V.pad_plain("Y") then
            local near = V.search_near
            if V.searching_now() then return nil end
            if near == nil then return "talk" end
            if near.kind ~= "stop" then return "search" end
            down_at = now
        elseif down_at ~= nil then
            if not vise.input.pad_is_down("Y") then
                down_at = nil
                return "talk"
            elseif now - down_at >= C.SEARCH_HOLD_S then
                down_at = nil
                return "search"
            end
        end
        return nil
    end

    local wait = 0.0
    -- every tick on duty
    function V.update_search(me: string, dt: number)
        clock += dt
        wait -= dt
        if wait <= 0 then
            wait = C.SEARCH_LOOK_S
            local before = V.search_near
            local near = look(me)
            if near ~= nil then near.seen = if before ~= nil and before.ped == near.ped then before.seen + C.SEARCH_LOOK_S else 0 end
            V.search_near = near
        end
        if vehicle_of(me) == nil then
            for _, h in C.LOOT_CONTROLS do -- an officer searches, he does not loot
                call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, false)
            end
            if V.pad == true and (V.search_near ~= nil or V.searching_now()) then
                for _, h in C.LOOT_SHARED do
                    call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, false)
                end
            end
        end
        update_finds(me, dt)
    end

    function V.leave_search() -- off duty
        V.search_near = nil
        V.cancel_finds(nil)
    end

    -- ---------------------------------------------------------------------
    -- On the screen
    -- ---------------------------------------------------------------------
    local TW, TILE, CHIP, GAP, PAD = 156, 138, 28, 12, 22
    local LOOKS = {
        illegal = { word = "ILLEGAL", bg = { 214, 40, 52, 1 }, ink = { 255, 255, 255, 1 } },
        fine = { word = "INFRACTION", bg = { 255, 178, 56, 1 }, ink = { 18, 20, 26, 1 } },
        legal = { word = "LEGAL", bg = { 34, 140, 84, 1 }, ink = { 255, 255, 255, 1 } },
    }

    local function tile(f: any, entry: any, x: number, y: number)
        local Draw = V.UI.draw
        local age = f.t - entry.at
        if age < 0 then -- not found yet
            Draw.round_rect(x, y + CHIP + 6, TW, TILE, 10, { 32, 51, 67, 0.45 })
            V.put("?", x + TW / 2, y + CHIP + 6 + TILE / 2 - 16, 32, "bold", { 126, 146, 166, 0.6 }, "center")
            return
        end
        local look_ = LOOKS[entry.status]
        local pop = math.clamp(age / 0.2, 0, 1)
        if entry.status ~= "legal" then -- a coloured edge
            Draw.round_rect(x - 3, y + CHIP + 3, TW + 6, TILE + 6, 12, look_.bg)
        end
        Draw.round_rect(x, y + CHIP + 6, TW, TILE, 10, { 62, 86, 108, 1 })
        local size = 118 * (0.7 + 0.3 * pop)
        V.picture(Items.picture(entry.id), x + (TW - size) / 2, y + CHIP + 6 + (TILE - size) / 2, size, size, { 255, 255, 255, pop })
        if age >= 0.3 then -- first the object, then the verdict
            Draw.round_rect(x, y, TW, CHIP, 6, look_.bg)
            V.put(look_.word, x + TW / 2, y + 8, 12, "bold", look_.ink, "center", TW - 12)
        end
        local text = if V.locale ~= nil then V.locale.text(entry.name) else entry.name
        for i, line in V.wrap_lines(entry, text, V.cap(11, "plain"), TW - 4) do
            if i <= 2 then
                V.put(line, x + TW / 2, y + CHIP + TILE + 17 + (i - 1) * 20, 11, "plain", C.G_W, "center", TW)
            end
        end
    end

    local function paint(f: any)
        local Draw = V.UI.draw
        local n = #f.items
        local W = math.max(560, PAD * 2 + n * TW + math.max(0, n - 1) * GAP)
        local H = 58 + (if n > 0 then CHIP + TILE + 62 else 0) + 46
        local x, y = (Draw.width() - W) / 2, Draw.height() - 56 - H
        Draw.set_alpha(math.min(1, f.t / 0.15, math.max(0, f.work + C.FINDS_KEEP_S - f.t) / 0.25))
        Draw.round_rect(x, y, W, H, 14, { 8, 20, 32, 0.9 })
        V.put(f.title, x + PAD, y + 19, 17, "bold", C.G_W)
        V.put(f.name, x + W - PAD, y + 21, 13, "plain", C.G_M, "right", W * 0.55)
        local tint = C.G_C
        for _, entry in f.items do
            if entry.status == "illegal" and f.t >= entry.at + 0.3 then tint = LOOKS.illegal.bg end
        end
        Draw.rect(x + PAD, y + 48, W - PAD * 2, 3, C.G_T)
        Draw.rect(x + PAD, y + 48, (W - PAD * 2) * math.clamp(f.t / f.work, 0, 1), 3, tint)
        local left = x + (W - n * TW - math.max(0, n - 1) * GAP) / 2
        for i, entry in f.items do
            tile(f, entry, left + (i - 1) * (TW + GAP), y + 64)
        end
        local fy = y + H - 34
        if not f.done then
            V.put("Fouille en cours...", x + W / 2, fy, 13, "plain", C.G_M, "center")
            return
        end
        local text, how = verdict(f)
        V.put(text, x + W / 2, fy, 14, "bold", if how == "illegal" then { 255, 120, 124, 1 } elseif how == "fine" then C.G_H else { 110, 220, 160, 1 }, "center", W - PAD * 2)
    end

    -- the button beside a body or a person
    local function paint_prompt(hold: boolean)
        local Draw = V.UI.draw
        local p = { key = "frisk", label = if hold then "Maintenir : fouiller" else "Fouiller" }
        local w = V.draw_prompt(p, 0, 0, 30, true) + 36
        local x, y = (Draw.width() - w) / 2, Draw.height() * 0.71
        Draw.round_rect(x, y, w, 50, 10, { 8, 20, 32, 0.82 })
        V.draw_prompt(p, x + 18, y + 10, 30)
    end

    function V.draw_finds()
        if V.finds ~= nil then
            V.record(paint, V.finds)
            V.UI.draw.set_alpha(1)
        elseif V.search_near ~= nil and M.show_hud() and (V.search_near.kind ~= "stop" or V.pad == true)
            and (V.search_near.kind ~= "person" or V.search_near.seen >= 0.5) then -- not for everybody who walks by
            paint_prompt(V.search_near.kind == "stop")
        end
    end
end
