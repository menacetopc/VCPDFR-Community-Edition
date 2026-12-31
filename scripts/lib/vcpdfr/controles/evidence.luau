-- VCPDFR: evidence. Illegal finds and the traces of a crime scene go into the backpack the game itself gives the player for loot,
-- worn on the back. From there into the trunk of the patrol car, and from the trunk into the station, to the prosecution
-- (carriere/prosecutor.luau). Only that ends the call: until then dispatch sends no new one.
-- Every piece keeps the name of the person it was found on. Backpack, trunk and waiting cases are saved, a restart loses nothing.
--   hand    what is in the backpack
--   trunk   what lies in the trunk of V.evidence.car; without a car (restart, car gone) in the next patrol car
-- Everything is one press on the context button: V.action_near, shared with bodies (search.luau) and traces (crime_scene.luau).
-- Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.
local Items = require("vcpdfr/controles/items")
local store = require("vcpdfr/technique/store")
local has_prop, BodyProp = pcall(require, "body_prop") -- ships with the VISE bundle

return function(M: any)
    local C: any, V: any = M.C, M.V
    local call, log, hint, valid, pos, vehicle_of, is_dead = M.call, M.log, M.hint, M.valid, M.pos, M.vehicle_of, M.is_dead

    C.EVIDENCE_MODELS = { "prop_am_con_bag_player_rucksack_01a", "prop_am_con_bag_player_duffle_01a" } -- the first the game knows
    C.EVIDENCE_WORK_S = 1.8 -- at the trunk
    C.EVIDENCE_DOOR_M = 6 -- hand it in this close to the station
    C.EVIDENCE_LOST_REP = -4
    C.TRUNK_DOOR = 5

    local bag: any = { hand = {}, trunk = {}, car = nil }
    V.evidence = bag
    V.evidence_work = nil -- at the trunk: { what, car, t }

    local cases: { any } = {} -- booked, waiting for their evidence
    local arrived: { [string]: number } = {} -- pieces at the station, by token
    local scenes: { [string]: any } = {} -- shootings: { secured, total }, by number
    local next_token = 0

    -- ---------------------------------------------------------------------
    -- What is in the bag
    -- ---------------------------------------------------------------------
    local function plain(list: { any }): { any }
        local out = {}
        for _, item in list do table.insert(out, { id = item.id, name = item.name, who = item.who, token = item.token, scene = item.scene, uid = item.uid }) end
        return out
    end
    local function save()
        store.set("evidence", if next_token > 0 -- the numbers never start again: the case files know them
            then { hand = plain(bag.hand), trunk = plain(bag.trunk), cases = cases, arrived = arrived, scenes = scenes, next = next_token } else nil)
    end
    do
        local saved = store.get("evidence")
        if type(saved) == "table" then
            next_token = tonumber(saved.next) or 0
            if type(saved.arrived) == "table" then arrived = saved.arrived end
            if type(saved.scenes) == "table" then scenes = saved.scenes end
            for _, part in { "hand", "trunk" } do
                for _, item in (if type(saved[part]) == "table" then saved[part] else {}) do
                    if type(item) == "table" and type(item.id) == "string" and #bag[part] < 60 then
                        table.insert(bag[part], { id = item.id, name = tostring(item.name or Items.NAMES[item.id] or item.id), who = item.who, token = item.token, scene = item.scene, uid = item.uid })
                    end
                end
            end
            for _, case in (if type(saved.cases) == "table" then saved.cases else {}) do
                if type(case) == "table" and type(case.name) == "string" and type(case.charges) == "table" then
                    table.insert(cases, case)
                end
            end
        end
    end

    -- is anything with this mark still on its way?
    local function on_the_way(what: string, value: any): boolean
        for _, part in { bag.hand, bag.trunk } do
            for _, item in part do
                if item[what] == value then return true end
            end
        end
        return false
    end

    -- entries: { id, name }; r: the record they belong to (nil: a crime scene); scene: its number
    function V.seize(entries: { any }, r: any, scene: string?)
        if #entries == 0 then return end
        if r ~= nil and r.evidence == nil then
            next_token += 1
            r.evidence = tostring(next_token)
        end
        for _, e in entries do
            local item: any = { id = e.id, name = e.name, token = if r ~= nil then r.evidence else nil, scene = scene, who = if r ~= nil then r.name else nil }
            if V.file_evidence ~= nil then item.uid = V.file_evidence(item, e.photo) end -- radio/mdt.luau
            table.insert(bag.hand, item)
        end
        if scene ~= nil and scenes[scene] ~= nil then scenes[scene].secured += #entries end
        save()
        log(string.format("evidence: %d bagged, %d in the backpack", #entries, #bag.hand))
        hint("PREUVES", "Mis sous scelles dans votre sac a dos. Deposez les preuves au commissariat pour clore l'intervention.", 6)
    end

    -- a shooting with this many traces; returns its number
    function V.open_scene(total: number): string
        for id in scenes do -- left over from people who never reached the station
            local wanted = on_the_way("scene", id)
            for _, case in cases do wanted = wanted or case.scene == id end
            if not wanted then scenes[id] = nil end
        end
        next_token += 1
        local id = "s" .. next_token
        scenes[id] = { secured = 0, total = total, claims = 0 }
        V.scene_id = id
        return id
    end

    -- somebody who fired there is under arrest: its traces are for that case (career.luau, make_case)
    function V.claim_scene(): string?
        local scene = if V.scene_id ~= nil then scenes[V.scene_id] else nil
        if scene == nil then return nil end
        scene.claims += 1
        scene.used = true
        save()
        return V.scene_id
    end

    -- the call is not over yet: no new one until the evidence is handed in
    function V.evidence_due(): boolean
        return #bag.hand + #bag.trunk > 0 or V.crime_scene ~= nil
    end

    -- ---------------------------------------------------------------------
    -- The prosecution
    -- ---------------------------------------------------------------------
    local function held(case: any): boolean
        return (case.evidence ~= nil and on_the_way("token", case.evidence))
            or (case.scene ~= nil and ((V.crime_scene ~= nil and V.scene_id == case.scene) or on_the_way("scene", case.scene)))
    end

    local function decide(case: any)
        local pieces = if case.evidence ~= nil then arrived[case.evidence] or 0 else 0
        if case.evidence ~= nil and pieces == 0 then -- lost: the thing itself proves nothing any more
            for _, c in case.charges do
                if c.bag then c.proven, c.how = false, "evidence" end
            end
        end
        local scene = if case.scene ~= nil then scenes[case.scene] else nil
        if scene ~= nil then scene.claims -= 1 end
        V.prosecute(case, pieces, scene)
    end

    -- true: a matter for the prosecution, now or when the evidence arrives (career.luau, court)
    function V.evidence_holds(case: any): boolean
        if case.evidence == nil and case.scene == nil then return false end
        if not held(case) then
            decide(case)
            return true
        end
        if #cases >= 12 then table.remove(cases, 1) end
        table.insert(cases, case)
        save()
        hint("PARQUET", "L'affaire contre " .. case.name .. " attend les preuves. Deposez-les au commissariat.", 7)
        return true
    end

    -- every case whose evidence is no longer on its way is weighed
    local function weigh()
        local done = false
        for i = #cases, 1, -1 do
            local case = cases[i]
            if not held(case) then
                done = true
                table.remove(cases, i)
                decide(case)
            end
        end
        for id, scene in scenes do
            if not (V.crime_scene ~= nil and V.scene_id == id) and not on_the_way("scene", id) and scene.claims <= 0 and not M.custody_open() then
                scenes[id] = nil
                if V.scene_id == id then V.scene_id = nil end
                done = true
                if not scene.used and scene.secured > 0 and not scene.lost then -- a shooting nobody was arrested for
                    V.prosecute({ name = "X", scene = id, charges = {} }, 0, scene)
                end
            end
        end
        if done then
            if #cases == 0 and #bag.hand + #bag.trunk == 0 and not M.custody_open() then table.clear(arrived) end
            save()
        end
    end

    local function hand_in()
        local items = bag.hand
        bag.hand = {}
        log(string.format("evidence: %d handed in", #items))
        if V.tell ~= nil then V.tell("evidence", items, "station") end
        for _, item in items do
            if item.token ~= nil then arrived[item.token] = (arrived[item.token] or 0) + 1 end
        end
        hint("PARQUET", string.format("%d preuves remises au parquet. Intervention close.", #items), 6)
        local ids, shown, whose, names = {}, {}, {}, {}
        for _, item in items do
            table.insert(ids, item.id)
            if #shown < 5 then table.insert(shown, { id = item.id, name = item.name, illegal = false, trace = true }) end
            if item.who ~= nil and not whose[item.who] and #names < 2 then
                whose[item.who] = true
                table.insert(names, item.who)
            end
        end
        V.show_finds({ title = "PREUVES DEPOSEES", name = table.concat(names, ", "), items = shown })
        vise.events.emit("vcpdfr.evidence", { items = table.concat(ids, " ", 1, math.min(#ids, 40)), count = #items }) -- docs/API.md
        weigh()
        save()
        if #bag.trunk == 0 then M.next_call() end
    end

    local function lost(items: { any })
        if V.tell ~= nil then V.tell("evidence", items, "lost") end
        for _, item in items do
            if item.scene ~= nil and scenes[item.scene] ~= nil then
                scenes[item.scene].secured -= 1
                scenes[item.scene].lost = scenes[item.scene].secured <= 0
            end
        end
        weigh()
        save()
    end

    local function burnt_down()
        local items = bag.trunk
        bag.trunk, bag.car = {}, nil
        log("evidence: lost with the car, " .. #items)
        V.change_rep(C.EVIDENCE_LOST_REP, "preuves perdues")
        hint("PREUVES", "Les preuves ont brule avec la voiture.", 6)
        lost(items)
    end

    -- the player gives the case up
    function V.drop_evidence()
        local items = bag.hand
        for _, item in bag.trunk do table.insert(items, item) end
        bag.hand, bag.trunk, bag.car = {}, {}, nil
        if V.leave_crime_scene ~= nil then V.leave_crime_scene() end
        log("evidence: given up, " .. #items)
        hint("PREUVES", "Dossier abandonne. Aucune poursuite, aucune prime.", 6)
        lost(items)
        M.next_call()
    end

    -- ---------------------------------------------------------------------
    -- Where the officer stands
    -- ---------------------------------------------------------------------
    local function behind(me: string, car: string?): boolean
        if car == nil or not valid(car) then return false end
        local x, y, z = pos(me)
        local cx, cy, cz = pos(car)
        local ok, fx, fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", car)
        if x == nil or cx == nil or not ok or type(fx) ~= "number" or math.abs((z :: number) - (cz :: number)) > 2 then return false end
        local dx, dy = x - (cx :: number), (y :: number) - (cy :: number)
        local ahead, right = dx * fx + dy * fy, dx * fy - dy * fx
        return ahead < -1.7 and ahead > -4.2 and math.abs(right) < 1.3
    end

    local function patrol_car(): string?
        if V.my_car ~= nil and valid(V.my_car) then return V.my_car end
        local ok, last = call("PLAYER::GET_PLAYERS_LAST_VEHICLE", "->h")
        return if ok and valid(last) and V.is_police_car(last) then last else nil
    end

    -- "store", "take" or "deliver" and the words for it
    local function action(me: string): (string?, string?)
        if vehicle_of(me) ~= nil or V.evidence_work ~= nil then return nil, nil end
        local station = M.station_distance(me)
        if #bag.hand > 0 then
            if station <= C.EVIDENCE_DOOR_M then return "deliver", "Deposer les preuves" end
            if station > C.STATION_RADIUS_M and behind(me, patrol_car()) then return "store", "Ranger les preuves dans le coffre" end
        elseif #bag.trunk > 0 and station <= C.STATION_RADIUS_M * 2 and behind(me, bag.car or patrol_car()) then
            return "take", "Prendre les preuves"
        end
        return nil, nil
    end

    local function work_at(me: string, what: string, car: string)
        V.evidence_work = { what = what, car = car, t = 0 }
        local x, y = pos(me)
        local cx, cy = pos(car)
        if x ~= nil and cx ~= nil then
            call("ENTITY::SET_ENTITY_HEADING", "h,f32->", me, math.atan2(-(cx - x), (cy :: number) - (y :: number))) -- radians
        end
        call("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", car, C.TRUNK_DOOR, false, false)
        V.ai("search", "TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->", me, C.SEARCH_SCENARIO,
            math.floor(C.EVIDENCE_WORK_S * 1000), true, 0, 0.0, false)
    end

    local shut: any = nil -- the trunk closes a moment later: { car, t }
    local function update_work(me: string, dt: number)
        if shut ~= nil then
            shut.t -= dt
            if shut.t <= 0 then
                if valid(shut.car) then call("VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", shut.car, C.TRUNK_DOOR, false) end
                shut = nil
            end
        end
        local w = V.evidence_work
        if w == nil then return end
        w.t += dt
        local gone = not valid(w.car) or is_dead(me) or vehicle_of(me) ~= nil
        if w.t < C.EVIDENCE_WORK_S and not gone then return end
        V.evidence_work = nil
        call("TASK::CLEAR_PED_TASKS", "h,b->", me, true)
        if valid(w.car) then shut = { car = w.car, t = 1.2 } end
        if gone then return end
        if w.what == "store" then
            for _, item in bag.hand do table.insert(bag.trunk, item) end
            if V.tell ~= nil then V.tell("evidence", bag.hand, "trunk") end
            bag.hand, bag.car = {}, w.car
            hint("PREUVES", "Les preuves sont dans le coffre. Deposez-les au commissariat.", 5)
        else
            for _, item in bag.trunk do table.insert(bag.hand, item) end
            bag.trunk, bag.car = {}, nil
            hint("PREUVES", "Portez les preuves a l'entree du commissariat.", 5)
        end
        save()
    end

    -- ---------------------------------------------------------------------
    -- The backpack you see: on the back, or in the trunk
    -- ---------------------------------------------------------------------
    local worn: any = nil
    local function show_worn(me: string, dt: number)
        local want = #bag.hand > 0 and vehicle_of(me) == nil and not is_dead(me) and not (V.evidence_work ~= nil and V.evidence_work.t > 0.6)
        if worn == nil then
            if not want or not has_prop then return end
            -- no bone given: body_prop takes the one of the spine beside it, so the backpack moves with the back
            worn = BodyProp.new({ models = C.EVIDENCE_MODELS, side = 0, forward = -0.2, height = 0.22, looks = 3,
                place_key = "lp_backpack_place", log = function(line: string) log("backpack: " .. line) end })
        end
        local fine, err = pcall(function() worn:update(dt, want, me) end)
        if not fine then
            log("backpack: not shown any more: " .. tostring(err))
            worn, has_prop = nil, false
        end
    end

    local model: any = nil
    local lying: any = nil -- { car, obj, stage, t }
    local function drop_lying()
        if lying ~= nil and lying.obj ~= nil and valid(lying.obj) then V.delete_entity(lying.obj) end
        lying = nil
    end
    local function show_lying(dt: number)
        if #bag.trunk == 0 or bag.car == nil or not valid(bag.car) then
            drop_lying()
            return
        end
        if lying ~= nil and lying.car ~= bag.car then drop_lying() end
        if lying == nil then
            model = model or vise.mm3_64(C.EVIDENCE_MODELS[1])
            lying = { car = bag.car, stage = "load", t = 0 }
            call("STREAMING::REQUEST_MODEL", "u64->", model)
        end
        local l = lying
        l.t += dt
        if l.stage == "done" then return end
        if l.t > 6 then
            log("backpack: not in the trunk, the game does not take the object")
            l.stage = "done"
            return
        end
        local x, y, z = pos(l.car)
        if x == nil then return end
        if l.stage == "load" then
            local ok, loaded = call("STREAMING::HAS_MODEL_LOADED", "u64->b", model)
            if ok and loaded == true then
                local made, queued = call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", model, x, y, (z :: number) + 3, false) -- over the car, moved at once
                if made and queued == 1 then l.stage = "find" end
            end
        elseif l.stage == "find" then
            local ok, h = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", x, y, (z :: number) + 3, 1.5, model, 0, false)
            if ok and valid(h) then
                l.obj, l.stage = h, "done"
                -- the car's own mark for its trunk floor; a usual place without it
                local side, back, up = 0.0, -1.75, 0.15
                local found, bone = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", l.car, vise.joaat("cargo_volume"))
                if found and type(bone) == "number" and bone > 0 then
                    local good, bx, by, bz = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", l.car, bone)
                    local fine, fx, fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", l.car)
                    if good and type(bx) == "number" and fine and type(fx) == "number" then
                        local dx, dy = bx - x, by - (y :: number)
                        local ahead = dx * fx + dy * fy
                        if ahead < -0.5 and ahead > -4 then side, back, up = dx * fy - dy * fx, ahead, bz - (z :: number) + 0.12 end
                    end
                end
                call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false)
                call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", h, l.car, -1, side, back, up, 0, 0, math.rad(90), false, false, false, false, 2)
            end
        end
    end

    -- ---------------------------------------------------------------------
    -- The context button: one thing at a time
    -- ---------------------------------------------------------------------
    V.action_near = nil -- { what, label }

    -- a trace at the officer's feet, a body, the bag, a trace a step away
    function V.choose_action(me: string): any
        local trace, d = nil, math.huge
        if V.trace_in_reach ~= nil then trace, d = V.trace_in_reach(me) end
        local label = if trace ~= nil then (if trace.kind == "photo" then "Photographier la scene" else "Relever la trace") else ""
        if trace ~= nil and d < 0.9 then return { what = "trace", label = label } end
        if V.search_near ~= nil then return { what = "body", label = "Fouiller" } end
        if V.arrest_near ~= nil then return { what = "body", label = "Arreter" } end
        local what, words = action(me)
        if what ~= nil then return { what = what, label = words } end
        return if trace ~= nil then { what = "trace", label = label } else nil
    end

    function V.do_action(me: string): boolean
        local a = V.choose_action(me)
        V.action_near = nil
        if a == nil then return false end
        if a.what == "trace" then
            return V.take_trace(me)
        elseif a.what == "body" then
            return V.body_button(me)
        elseif a.what == "deliver" then
            hand_in()
        else
            work_at(me, a.what, (if a.what == "take" then bag.car or patrol_car() else patrol_car()) :: string)
        end
        return true
    end

    local poll = 0.0
    -- every tick on duty
    function V.update_evidence(me: string, dt: number)
        update_work(me, dt)
        show_worn(me, dt)
        show_lying(dt)
        poll -= dt
        if poll > 0 then return end
        poll = 1
        if #cases > 0 or next(scenes) ~= nil then weigh() end
        if #bag.trunk > 0 then
            if bag.car == nil then
                bag.car = patrol_car()
            elseif not valid(bag.car) then
                bag.car = nil -- the game took the car away: the next patrol car has it
            else
                local ok, burnt = call("ENTITY::IS_ENTITY_DEAD", "h->b", bag.car)
                if ok and burnt == true then burnt_down() end
            end
        end
    end

    -- off duty, or the script unloads: nothing is lost, only not shown
    function V.hide_evidence()
        V.evidence_work, V.action_near = nil, nil
        if worn ~= nil then
            pcall(function() worn:remove() end)
            worn = nil
        end
        drop_lying()
    end
end
