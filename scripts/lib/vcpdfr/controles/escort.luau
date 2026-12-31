-- VCPDFR: a hand on the arm. The officer leads a cuffed prisoner: they go a step ahead on the officer's right, hands behind the
-- back, walk, run and stop with them. For the officer of the prisoner transport (missions/scene.luau) and for you.
-- How it is done, the clips and the measurements come from Florinida FR by ItsMK1 (GPL-3.0), patrol/native-custody.inc: the
-- prisoner is attached to the officer and plays the game's own cuffed steps, the officer's right arm holds one frame of the
-- arrest clip while the legs stay their own.
-- Where it cannot be done (a wall, a clip that does not load) they simply follow, as before.
-- Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.
return function(M: any)
    local C: any, V: any = M.C, M.V
    local log, call, valid, pos = M.log, M.call, M.valid, M.pos

    C.ESCORT_HOLD = true -- false: prisoners only follow
    C.ESCORT_REACH_M = 2.6 -- the arm is taken from this close
    C.ESCORT_X, C.ESCORT_Y = 0.61, 0.50 -- the prisoner in the officer's frame: right, ahead. Measured together with ESCORT_PHASE
    C.ESCORT_PHASE = 0.4641 -- the frame of the arrest clip with the hand on the elbow
    C.ESCORT_BLEND_S = 0.35
    C.ESCORT_AGAIN_S = 1.5 -- after a wall
    C.ESCORT_LOAD_S = 6
    -- gameplay@locomotion@male_type@arrest@handcuffs@back: @idle@stance_left, @walk@stance_neutral, @run@stance_neutral
    local STEPS = {
        { dict = 0xF672DE2B, clip = 0x71C21326, below = 0.25 },
        { dict = 0x7378D35E, clip = 0xE61DC582, below = 2.6, covers = 1.81 }, -- metres a second at speed 1
        { dict = 0xF9459591, clip = 0xE61DC582, below = math.huge, covers = 4.5 },
    }
    local ARM_FILTER = 0x72BC0F25
    local PAIR, OFFICER = C.ARREST_DICT or 0xF89EC4E3, C.ARREST_ATT or 0x70DE28AD -- controles/command.luau

    local grips: { [string]: any } = {} -- prisoner -> grip
    local loaded, broken = false, false

    local function yes(name: string, sig: string, ...: any): boolean
        local ok, v = call(name, sig, ...)
        return ok and v == true
    end

    -- ScriptedAnimParams as in controles/command.luau; arm: only the right arm, over whatever the legs do
    local function play(ped: string, dict: number, clip: number, phase: number, speed: number, arm: boolean): boolean
        local p = buffer.create(0x90)
        buffer.writeu32(p, 0x08, dict)
        buffer.writeu32(p, 0x0C, clip)
        buffer.writef32(p, 0x10, phase)
        buffer.writef32(p, 0x14, speed)
        buffer.writef32(p, 0x18, 1)
        if arm then buffer.writeu32(p, 0x1C, ARM_FILTER) end
        buffer.writef32(p, 0x20, 0.2)
        buffer.writef32(p, 0x24, 0.2)
        buffer.writei32(p, 0x28, -1)
        buffer.writeu32(p, 0x38, if arm then 49 else 1)
        if arm then buffer.writeu32(p, 0x40, 1) end
        buffer.writef32(p, 0x50, -1)
        return V.ai("escort", "TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,sbuf->", ped, p)
    end
    -- a clip on the right arm only; also for the hand on the holster (controles/readiness.luau)
    function V.play_arm(ped: string, dict: number, clip: number, phase: number, speed: number): boolean return play(ped, dict, clip, phase, speed, true) end
    local function playing(ped: string, dict: number, clip: number): boolean return yes("ENTITY::IS_ENTITY_PLAYING_ANIM", "h,u32,u32,i32->b", ped, dict, clip, 1) end

    local function ready(g: any, dt: number): boolean
        if broken then return false end
        local dicts = { PAIR, STEPS[1].dict, STEPS[2].dict, STEPS[3].dict }
        if not loaded then
            for _, d in dicts do
                if not yes("STREAMING::DOES_ANIM_DICT_EXIST", "u32->b", d) then
                    broken = true
                    log(string.format("escort: clips %08X are not in this game, prisoners only follow", d))
                    return false
                end
            end
            for _, d in dicts do call("STREAMING::REQUEST_ANIM_DICT", "u32->", d) end
            loaded = true
        end
        for _, d in dicts do
            if not yes("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", d) then
                g.load_t = (g.load_t or 0) + dt
                if g.load_t > C.ESCORT_LOAD_S then
                    g.load_t, loaded = 0, false -- asked for again
                    g.tries += 1
                end
                return false
            end
        end
        return true
    end

    local function frame(leader: string): (number?, number, number, number)
        local x, y, z = pos(leader)
        local ok, h = call("ENTITY::GET_ENTITY_HEADING", "h->f32", leader) -- radians
        if x == nil or not ok or type(h) ~= "number" then return nil, 0, 0, 0 end
        return x, y :: number, z :: number, h
    end
    -- a point in the officer's frame: right, ahead
    local function beside(x: number, y: number, h: number, right: number, ahead: number): (number, number)
        return x + math.cos(h) * right - math.sin(h) * ahead, y + math.sin(h) * right + math.cos(h) * ahead
    end
    -- room up to the prisoner's far shoulder? Looked at over their head, they would be in the way themselves
    local function room(leader: string, right: number, ahead: number): boolean
        local x, y, z, h = frame(leader)
        if x == nil then return false end
        local px, py = beside(x, y, h, right, ahead)
        local ok, clear = call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_COORD", "h,v3,b,b->b", leader, px, py, z + 1.05, true, false)
        return not ok or clear == true
    end

    local function let_go(g: any)
        if not g.held then return end
        g.held = false
        if g.posed and valid(g.leader) then call("TASK::STOP_ANIM_TASK", "h,u32,u32,f32->", g.leader, PAIR, OFFICER, 0.2) end
        g.posed = nil
        if valid(g.person) then
            if g.step ~= nil then call("TASK::STOP_ANIM_TASK", "h,u32,u32,f32->", g.person, g.step.dict, g.step.clip, 0.2) end
            call("ENTITY::DETACH_ENTITY", "h,b,b->", g.person, true, true)
        end
        g.step = nil
    end

    local function attach(g: any)
        local t = math.min(1, g.t / C.ESCORT_BLEND_S)
        call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", g.person, g.leader, -1,
            g.right + (C.ESCORT_X - g.right) * t, g.ahead + (C.ESCORT_Y - g.ahead) * t, 0, 0, 0, g.turn * (1 - t), false, false, false, true, 2)
        g.settled = t >= 1
    end

    local function take_arm(g: any)
        local x, y, _, h = frame(g.leader)
        local px, py = pos(g.person)
        if x == nil or px == nil then return end
        local dx, dy = px - x, (py :: number) - y
        local right, ahead = dx * math.cos(h) + dy * math.sin(h), dy * math.cos(h) - dx * math.sin(h)
        if math.sqrt((right - C.ESCORT_X) ^ 2 + (ahead - C.ESCORT_Y) ^ 2) > C.ESCORT_REACH_M or not room(g.leader, C.ESCORT_X * 1.4, C.ESCORT_Y * 1.4) then
            g.wait = 0.25
            return
        end
        local ok, ph = call("ENTITY::GET_ENTITY_HEADING", "h->f32", g.person)
        g.right, g.ahead = right, ahead
        g.turn = if ok and type(ph) == "number" then (ph - h + math.pi) % (2 * math.pi) - math.pi else 0
        g.held, g.t, g.settled, g.wall_t, g.step_t, g.pose_t, g.poses = true, 0, false, 0, 9, 9, 0
        attach(g)
        if not g.told then
            g.told = true
            log("escort: hand on the arm")
        end
    end

    -- the prisoner's steps go with the officer's speed
    local function steps(g: any, dt: number)
        g.step_t += dt
        if g.step_t < 0.3 then return end
        local v = M.speed(g.leader)
        local want = STEPS[3]
        for i = 2, 1, -1 do
            if v < STEPS[i].below then want = STEPS[i] end
        end
        local rate = if want.covers == nil then 1 else math.clamp(v / want.covers, 0.5, 1.5)
        local on = g.step ~= nil and playing(g.person, g.step.dict, g.step.clip)
        if on and want == g.step and math.abs(rate - g.rate) < 0.2 then return end
        local phase = 0
        if on and want == g.step then -- only the speed changes: the stride goes on
            local ok, at = call("ENTITY::GET_ENTITY_ANIM_CURRENT_TIME", "h,u32,u32->f32", g.person, want.dict, want.clip)
            if ok and type(at) == "number" and at >= 0 and at < 1 then phase = at end
        end
        play(g.person, want.dict, want.clip, phase, rate, false)
        g.step, g.rate, g.step_t = want, rate, 0
    end

    local function pose(g: any, dt: number)
        g.pose_t += dt
        if yes("WEAPON::IS_PED_ARMED", "h,i32->b", g.leader, 4) then -- a weapon needs that arm
            if g.posed then
                g.posed = nil
                call("TASK::STOP_ANIM_TASK", "h,u32,u32,f32->", g.leader, PAIR, OFFICER, 0.2)
            end
            g.poses = 0
            return
        end
        if g.pose_t < 0.7 then return end
        if g.posed and playing(g.leader, PAIR, OFFICER) then
            if g.pose_t > 3 then g.poses = 0 end
            return
        end
        if g.poses >= 5 then return end
        play(g.leader, PAIR, OFFICER, C.ESCORT_PHASE, 0, true)
        g.posed, g.pose_t, g.poses = true, 0, g.poses + 1
    end

    -- ---------------------------------------------------------------------
    -- For the others
    -- ---------------------------------------------------------------------
    function V.escort_start(leader: string, person: string)
        if not C.ESCORT_HOLD or broken then return end
        local g = grips[person]
        if g ~= nil and g.leader == leader then return end
        if g ~= nil then let_go(g) end
        grips[person] = { leader = leader, person = person, held = false, wait = 0, tries = 0 }
    end
    function V.escort_stop(person: string)
        local g = grips[person]
        if g == nil then return end
        grips[person] = nil
        let_go(g)
    end
    function V.escort_clear()
        for person in table.clone(grips) do V.escort_stop(person) end
    end
    -- held right now: no walking task for them, they go along by themselves
    function V.escort_holds(person: string): boolean
        local g = grips[person]
        return g ~= nil and g.held
    end
    function V.escorted_by(leader: string): string?
        for person, g in grips do
            if g.leader == leader then return person end
        end
        return nil
    end

    -- every frame
    function V.update_escorts(dt: number)
        for person, g in table.clone(grips) do
            local usable = valid(person) and valid(g.leader) and not M.is_dead(person) and not M.is_dead(g.leader)
                and M.vehicle_of(person) == nil and M.vehicle_of(g.leader) == nil
            if not usable or broken or g.tries >= 3 then
                if usable then log("escort: not possible here, the prisoner follows") end
                V.escort_stop(person)
                continue
            end
            if yes("PED::IS_PED_RAGDOLL", "h->b", g.leader) or yes("PED::IS_PED_RAGDOLL", "h->b", person) then
                let_go(g)
                g.wait = C.ESCORT_AGAIN_S
                continue
            end
            if not g.held then
                g.wait -= dt
                if g.wait <= 0 and ready(g, dt) then take_arm(g) end
                continue
            end
            g.t += dt
            g.wall_t += dt
            if g.wall_t >= 0.1 then
                g.wall_t = 0
                if not room(g.leader, C.ESCORT_X * 1.4, C.ESCORT_Y * 1.4) then -- a door frame, a wall: behind the officer until there is room
                    let_go(g)
                    g.wait = C.ESCORT_AGAIN_S
                    local x, y, z, h = frame(g.leader)
                    if x ~= nil and room(g.leader, 0.4, -1.1) then
                        local bx, by = beside(x, y, h, 0.3, -0.8)
                        call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", person, bx, by, z, false, false, false, 0.0)
                    end
                    continue
                end
            end
            if not g.settled then
                attach(g)
            elseif g.t > 0.9 and not g.sure then
                if yes("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", person, g.leader) then
                    g.sure = true
                else
                    g.tries += 1
                    let_go(g)
                    g.wait = C.ESCORT_AGAIN_S
                    continue
                end
            end
            steps(g, dt)
            pose(g, dt)
        end
    end

    -- ---------------------------------------------------------------------
    -- You: a line in the radio takes the arm of the nearest prisoner, and lets go again
    -- ---------------------------------------------------------------------
    function V.toggle_escort(me: string): string
        local mine = V.escorted_by(me)
        if mine ~= nil then
            V.escort_stop(mine)
            return "Vous lachez le bras du detenu."
        end
        local best, best_d = nil, 6
        for _, p in M.prisoners() do
            if (p.stage == "cuffed" or p.stage == "escort") and not (V.cuffs_busy ~= nil and V.cuffs_busy(p.ped)) then
                local d = M.dist_between(me, p.ped)
                if d < best_d then best, best_d = p, d end
            end
        end
        if best == nil or M.vehicle_of(me) ~= nil then return "Aucun detenu menotte pres de vous." end
        V.escort_start(me, best.ped)
        if V.escorted_by(me) == nil then return "Impossible ici : le detenu vous suit." end
        return "Vous tenez " .. best.name .. " par le bras."
    end
end
