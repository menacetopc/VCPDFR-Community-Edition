-- VCPDFR: what a search looks like, and the search of bodies.
-- Every search shows its finds as pictures: one after the other in a menu at the bottom, green = legal, red = illegal.
-- How searches of people and cars work is not decided here: they start from the radio, controles/interactions.luau does the car.
-- New is only the body: while on duty Y searches it (keyboard: the stop key) instead of the game's looting. Pressed again,
-- the person is handcuffed on the ground (controles/downed.luau).
-- Nothing changes hands: the officer finds what the record says (r.carry, r.contraband), everyday things only fill it up.
-- Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.
local Items = require("vcpdfr/controles/items")

return function(M: any)
    local C: any, V: any = M.C, M.V
    local call, log, hint, valid, dist_between, vehicle_of, is_dead = M.call, M.log, M.hint, M.valid, M.dist_between, M.vehicle_of, M.is_dead

    C.SEARCH_BODY_M = 2.4
    C.SEARCH_LEAVE_M = 4.0 -- further away the search of a body ends
    C.SEARCH_LOOK_S = 0.25 -- how often a body is looked for
    C.FINDS_START_S, C.FINDS_ITEM_S = 0.4, 0.75 -- until the first find, then per find
    C.FINDS_KEEP_S = 9 -- the finds stay on the screen after the search
    C.BODY = { id = "self", title = "Fouille", on_foot = true, warrant = 0.15, contraband = 0.35 }
    -- The game's own looting. Its actions are named by joaat like the others we use (INPUT_ENTER is 0xCEFD9220):
    -- INPUT_LOOT, LOOT2, LOOT3, LOOT_ALL, LOOT_AMMO, LOOT_ALIVE_COMPONENT
    C.LOOT_CONTROLS = { 0x41AC83D1, 0x399C6619, 0x27D1C284, 0xB99A093F, 0xC23D7B9E, 0xFF8109D8 }
    -- What else sits on Y: INPUT_ENTER, INPUT_CONTEXT, INPUT_CONTEXT_Y. Only taken away next to a body.
    C.LOOT_SHARED = { 0xCEFD9220, 0xB73BCA77, 0xD51B784F }
    C.SEARCH_SCENARIO = 0xA23C560A -- the officer rummages, as at a car

    V.finds = nil -- the search on the screen, see V.show_finds
    V.search_near = nil -- the body in reach
    V.arrest_near = nil -- a searched one, ready to be arrested

    -- ---------------------------------------------------------------------
    -- What is found
    -- ---------------------------------------------------------------------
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
            table.insert(list, { id = id, name = Items.NAMES[id], illegal = false })
        end
        if find ~= nil then
            local id = Items.id_of(find.text)
            -- illegal: it justifies an arrest, or a ticket the fine catalogues know (C.OFFENSES, C.FOOT_OFFENSES)
            local fine = not find.arrest and (car or on_foot)
            -- without a picture of its own the text says what it is
            local entry = { id = id, name = if id == "evidence" then find.text else Items.NAMES[id], illegal = find.arrest == true or fine, fine = fine }
            table.insert(list, if #list == 0 then 1 else 2 + math.floor(M.rand() * #list), entry) -- never the first one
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
    -- The finds on the screen. This only shows: whatever the search means is decided by the caller.
    -- ---------------------------------------------------------------------
    -- o: title, name, items; work = seconds until everything is shown; s = its stop; after() when everything is shown;
    -- record, key: whose things they are and from where, the illegal ones go into the evidence bag once
    local function shown(f: any)
        if f.record ~= nil then
            if V.tell ~= nil then V.tell("search", f.record, f.title, f.items) end
            local mark = "bagged_" .. tostring(f.key)
            local take = {}
            for _, entry in f.items do
                if entry.illegal and not entry.fine and not f.record[mark] then table.insert(take, entry) end -- for a ticket the ticket is enough
            end
            if #take > 0 then
                f.record[mark] = true
                V.seize(take, f.record)
            end
        end
        if f.after ~= nil then f.after() end
    end

    function V.show_finds(o: any)
        local before = V.finds
        V.finds = nil
        if before ~= nil and not before.done then shown(before) end -- nothing of it is lost
        local n = #o.items
        o.t, o.done = 0, false
        o.work = o.work or C.FINDS_START_S + math.max(1, n) * C.FINDS_ITEM_S
        for i, entry in o.items do
            entry.at = C.FINDS_START_S + (i - 1) * (o.work - C.FINDS_START_S) / n
        end
        V.finds = o
    end

    function V.hide_finds()
        V.finds = nil
    end

    local function verdict(f: any): (string, boolean)
        if f.items[1] ~= nil and f.items[1].trace then return "Mis sous scelles", false end
        local fine = false
        for _, entry in f.items do
            if entry.illegal and not entry.fine then return if f.body ~= nil then "Objet illegal trouve" else "Objet illegal trouve : arrestation justifiee", true end
            fine = fine or entry.fine == true
        end
        if fine then return if f.body ~= nil then "Objet illegal trouve" else "Infraction constatee : contravention possible", true end
        return "Rien d'illegal", false
    end
    V.finds_verdict = verdict

    local function update_finds(me: string, dt: number)
        local f = V.finds
        if f == nil then return end
        f.t += dt
        if f.body ~= nil and not f.done
            and (is_dead(me) or vehicle_of(me) ~= nil or not valid(f.body) or dist_between(me, f.body) > C.SEARCH_LEAVE_M) then
            V.finds = nil
            call("TASK::CLEAR_PED_TASKS", "h,b->", me, true)
            hint("RECHERCHE", "Fouille interrompue.", 4)
            return
        end
        if not f.done and f.t >= f.work then
            f.done = true
            local names, ids = {}, {}
            for _, entry in f.items do
                table.insert(names, entry.id .. (if entry.illegal then "=illegal" else "=legal"))
                table.insert(ids, entry.id)
            end
            log("search done: " .. (if #names > 0 then table.concat(names, ", ") else "nothing"))
            shown(f)
            if f.items[1] ~= nil and f.items[1].trace then return end
            vise.events.emit("vcpdfr.search", { name = f.name, items = table.concat(ids, " "), result = if select(2, verdict(f)) then "illegal" else "legal" }) -- docs/API.md
        end
        if f.s ~= nil and M.stop() ~= f.s then f.t = math.max(f.t, f.work + C.FINDS_KEEP_S - 2) end -- the stop is over: two seconds to read
        if f.t >= f.work + C.FINDS_KEEP_S then V.finds = nil end
    end

    -- the radio's line "Palper": the check itself is done at once, as it always was
    function V.frisk(r: any)
        r.frisked = true
        local s = M.stop()
        local function tell()
            V.result("Fouille", if r.carry ~= nil then "Vous avez trouve " .. r.carry.text .. "." else "Rien sur eux.")
        end
        if V.searching ~= nil then -- the car is being searched: its finds stay on the screen
            tell()
            return
        end
        V.show_finds({ title = "FOUILLE", name = r.name, items = person_finds(r, s ~= nil and s.foot == true), s = s, after = tell, record = r, key = "person" })
    end

    -- ---------------------------------------------------------------------
    -- A body in reach
    -- ---------------------------------------------------------------------
    local searched: { [string]: any } = {} -- bodies, once: their records
    local people: { [string]: any } = {} -- the persons of our stops: a body keeps its record
    local people_n = 0

    local function human(h: string): boolean
        local ok, model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
        return not (ok and type(model) == "string" and C.ANIMAL_MODELS ~= nil and C.ANIMAL_MODELS[string.upper(string.sub(model, 3))])
    end

    -- two answers: a body to search, a searched one to arrest
    local function look(me: string): (string?, string?)
        if vehicle_of(me) ~= nil or V.searching ~= nil or (V.finds ~= nil and V.finds.body ~= nil and not V.finds.done) then return nil, nil end
        local s = M.stop()
        if s ~= nil and people[s.driver] == nil then
            if people_n >= 40 then people, people_n = {}, 0 end
            people[s.driver], people_n = s.record, people_n + 1
        end
        local around = V.nearby_peds(me)
        V.watch_attackers(me, around)
        local reach = C.SEARCH_BODY_M
        if V.talk_ready then -- Y talks here, unless the body lies closer than the colleague
            if s ~= nil or V.scene_near ~= nil or V.cop_near == nil then return nil, nil end
            reach = math.min(reach, dist_between(me, V.cop_near))
        end
        if V.securing ~= nil then return nil, nil end
        for h in people do table.insert(around, h) end -- in case the game leaves the dead out
        local best, best_d = nil, reach
        for _, h in around do
            if h ~= me and valid(h) then
                local d = dist_between(me, h)
                if d <= best_d and not V.is_secured(h) and V.ped_down(h) and vehicle_of(h) == nil and human(h) and not M.is_cop_quiet(h) and not M.taken(h)
                    and not (V.car_first ~= nil and V.car_first(me, d)) then
                    best, best_d = h, d
                end
            end
        end
        if best ~= nil and searched[best] ~= nil then return nil, best end
        return best, nil
    end

    -- Y next to a body: search it, the second time arrest
    function V.body_button(me: string): boolean
        local body = V.arrest_near
        if V.search_near == nil and body ~= nil and valid(body) and searched[body] ~= nil then
            V.arrest_near = nil
            V.hide_finds()
            return V.secure_down(me, body, searched[body])
        end
        return V.search_begin(me)
    end

    function V.search_begin(me: string): boolean
        local body = V.search_near
        if body == nil or not valid(body) then return false end
        V.search_near = nil
        local r = people[body] or V.record_for(body, C.BODY, false)
        V.show_finds({ title = "FOUILLE", name = r.name, items = person_finds(r, true), body = body, record = r, key = "person", after = function()
            searched[body], r.frisked = r, true
            call("TASK::CLEAR_PED_TASKS", "h,b->", me, true)
        end })
        local x, y = M.pos(me)
        local bx, by = M.pos(body)
        if x ~= nil and bx ~= nil then
            call("ENTITY::SET_ENTITY_HEADING", "h,f32->", me, math.atan2(-(bx - x), (by :: number) - (y :: number))) -- radians
        end
        V.ai("search", "TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->", me, C.SEARCH_SCENARIO,
            math.floor(V.finds.work * 1000), true, 0, 0.0, false)
        return true
    end

    local wait = 0.0
    -- every tick on duty
    function V.update_search(me: string, dt: number)
        wait -= dt
        if wait <= 0 then
            wait = C.SEARCH_LOOK_S
            V.search_near, V.arrest_near = look(me)
            V.action_near = V.choose_action(me)
        end
        if vehicle_of(me) == nil then
            for _, h in C.LOOT_CONTROLS do -- an officer searches, he does not loot
                call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, false)
            end
            if V.pad == true and V.action_near ~= nil then
                for _, h in C.LOOT_SHARED do
                    call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, false)
                end
            end
        end
        update_finds(me, dt)
        V.update_downed(me, dt)
        V.update_crime_scene(me, dt)
        V.update_evidence(me, dt)
    end

    function V.leave_search() -- off duty
        V.search_near, V.arrest_near = nil, nil
        V.leave_downed(M.player_ped())
        if V.crime_scene ~= nil then V.leave_crime_scene() end
        V.hide_evidence()
        V.hide_finds()
    end

    -- ---------------------------------------------------------------------
    -- On the screen
    -- ---------------------------------------------------------------------
    local TW, TILE, CHIP, GAP, PAD = 150, 122, 26, 12, 22 -- units of a screen 1080 high
    local PICTURE, POP_S = 108, 0.2
    local RED, GREEN, WHITE = { 214, 40, 52, 1 }, { 34, 140, 84, 1 }, { 255, 255, 255, 1 }
    local BLUE = { 14, 104, 255, 1 } -- a trace of a crime scene is neither
    local RADIO_W = 436 -- the open radio, bottom right

    local function paint(f: any, beside: boolean)
        local Draw = V.UI.draw
        local n = #f.items
        local full = math.max(560, PAD * 2 + n * TW + math.max(0, n - 1) * GAP)
        local right = Draw.width() - (if beside then RADIO_W else 24)
        local k = math.min(1, (right - 24) / full) -- narrow screens
        local W, H = full * k, (58 + (if n > 0 then CHIP + TILE + 58 else 0) + 42) * k
        local x, y = math.clamp((Draw.width() - W) / 2, 24, math.max(24, right - W)), Draw.height() - 40 - H
        local function put(text: string, tx: number, ty: number, size: number, face: string, col: any, align: string?, room: number?)
            V.put(text, tx, ty, size * k, face, col, align, room)
        end
        Draw.set_alpha(math.min(1, f.t / 0.15, math.max(0, f.work + C.FINDS_KEEP_S - f.t) / 0.25))
        Draw.round_rect(x, y, W, H, 14 * k, { 8, 20, 32, 0.9 })
        put(f.title, x + PAD * k, y + 19 * k, 17, "bold", C.G_W, nil, W * 0.55)
        put(f.name, x + W - PAD * k, y + 21 * k, 13, "plain", C.G_M, "right", W * 0.4)
        local line = GREEN
        for _, entry in f.items do
            if entry.illegal and f.t >= entry.at then line = RED end
        end
        Draw.rect(x + PAD * k, y + 48 * k, W - PAD * 2 * k, 3 * k, C.G_T)
        Draw.rect(x + PAD * k, y + 48 * k, (W - PAD * 2 * k) * math.clamp(f.t / f.work, 0, 1), 3 * k, line)

        local left = x + (W - (n * TW + math.max(0, n - 1) * GAP) * k) / 2
        local w, side, top = TW * k, TILE * k, y + (64 + CHIP + 6) * k
        for i, entry in f.items do
            local tx = left + (i - 1) * (TW + GAP) * k
            local age = f.t - entry.at
            if age >= 0 then
                local tint = if entry.trace then BLUE elseif entry.illegal then RED else GREEN
                Draw.round_rect(tx - 3 * k, top - 3 * k, w + 6 * k, side + 6 * k, 12 * k, tint)
                Draw.round_rect(tx, top, w, side, 10 * k, { 62, 86, 108, 1 })
                Draw.round_rect(tx, top - (CHIP + 6) * k, w, CHIP * k, 6 * k, tint)
                put(if entry.trace then "PREUVE" elseif entry.illegal then "ILLEGAL" else "LEGAL", tx + w / 2, top - (CHIP - 2) * k, 12, "bold", WHITE, "center", w - 12 * k)
                local text = if V.locale ~= nil then V.locale.text(entry.name) else entry.name
                for row, words in V.wrap_lines(entry, text, V.cap(11 * k, "plain"), w - 4) do
                    if row <= 2 then
                        put(words, tx + w / 2, top + side + (11 + (row - 1) * 20) * k, 11, "plain", C.G_W, "center", w)
                    end
                end
                local pop = math.clamp(age / POP_S, 0, 1)
                local size = PICTURE * k * (0.8 + 0.2 * pop)
                V.picture(Items.picture(entry.id), tx + (w - size) / 2, top + (side - size) / 2, size, size, { 255, 255, 255, pop })
            else
                Draw.round_rect(tx, top, w, side, 10 * k, { 32, 51, 67, 0.45 })
            end
        end

        local fy = y + H - 34 * k
        if f.done then
            local text, bad = verdict(f)
            put(text, x + W / 2, fy, 14, "bold", if bad then { 255, 120, 124, 1 } else { 110, 220, 160, 1 }, "center", W - PAD * 2 * k)
        else
            put("Fouille en cours...", x + W / 2, fy, 13, "plain", C.G_M, "center", W - PAD * 2 * k)
        end
    end

    -- the button beside a body
    local function paint_prompt(label: string, y: number)
        local Draw = V.UI.draw
        local p = { key = "frisk", label = label }
        local w = V.draw_prompt(p, 0, 0, 30, true) + 36
        local x = (Draw.width() - w) / 2
        Draw.round_rect(x, y, w, 50, 10, { 8, 20, 32, 0.82 })
        V.draw_prompt(p, x + 18, y + 10, 30)
    end

    -- beside: the radio is open. false = no room for the pictures, the caller shows the text instead
    function V.draw_finds(beside: boolean?): boolean
        local Draw = V.UI.draw
        if V.finds == nil then
            local label = if V.action_near ~= nil then V.action_near.label else nil
            if beside ~= true and label ~= nil and M.show_hud() then paint_prompt(label, Draw.height() * 0.71) end
            return true
        end
        local drawn = true
        if beside ~= true then
            V.record(paint, V.finds, false)
            Draw.set_alpha(1)
            if V.action_near ~= nil and (V.finds.done or V.finds.body == nil) then paint_prompt(V.action_near.label, Draw.height() - 420) end -- over the finds
        elseif not V.record_beside(paint, V.finds, true) then
            drawn = Draw.count == nil or Draw.count() < 150 -- the game draws ~360 pieces a frame
            if drawn then paint(V.finds, true) end
        end
        Draw.set_alpha(1)
        return drawn
    end
end
