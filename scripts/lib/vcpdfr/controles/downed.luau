-- VCPDFR: securing somebody who is down after a fight, dead or knocked out, as the police does for its own safety.
-- First Y searches (controles/search.luau), then Y handcuffs: the officer kneels down and cuffs the hands behind the back,
-- the person stays on the ground and does not get up. Only an ambulance takes them away (missions/scene.luau), never the
-- prisoner transport.
-- The game only plays a clip on somebody who is alive for it. So the dead are made alive for the game in the very tick the
-- clip starts, and held still in its last pose afterwards: nobody stands up, nobody moves.
-- Clip, layout and timing (prone_arrest_v2) as measured by github.com/ItsMK1/florinida-fr (GPL-3.0).
-- Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.
return function(M: any)
    local C: any, V: any = M.C, M.V
    local call, log, hint, valid, pos, dist_between, vehicle_of, is_dead = M.call, M.log, M.hint, M.valid, M.pos, M.dist_between, M.vehicle_of, M.is_dead

    C.PRONE_DICT = 0x5CC66499 -- gameplay@grapple@unarmed@arrest_pt2@combat
    C.PRONE_ATT, C.PRONE_VIC = 0x25C329D9, 0x746CDC7D -- prone_arrest_v2, 11.33 s
    C.PRONE_MS = 11333
    -- the person this far right / ahead of the officer, turned by this angle
    C.PRONE_SIDE, C.PRONE_AHEAD, C.PRONE_TURN = -0.32696, 0.38425, math.rad(-42.0)
    C.PRONE_FREE_S = 6.3 -- the officer stands again from 6.0 s on
    C.PRONE_HOLD_S = 9.0 -- the hands have been behind the back since 3 s; from here on the pose is held
    C.PRONE_LOAD_S = 3
    C.PRONE_PLACE_TRIES = 4
    C.WAKE_AGAIN_S, C.WAKE_TRIES = 0.5, 4
    C.BONE_HEAD, C.BONE_PELVIS = 0x34C53E77, 0x8133DE19
    C.SECURED_LEFT_M = 250 -- left behind further away than this
    C.PATIENT_M = 60 -- an ambulance called this close comes for the person

    V.securing = nil -- what is under way: { ped, r, stage, t, ... }
    V.secured = {} -- on the ground in handcuffs, waiting for an ambulance: { ped, name, case, blip, limp, poll }

    -- ---------------------------------------------------------------------
    -- Who is down
    -- ---------------------------------------------------------------------
    local function yes(name: string, ped: string): boolean
        local ok, on = call(name, "h->b", ped)
        return ok and on == true
    end

    -- dead, or lying there knocked out
    function V.ped_down(ped: string): boolean
        return is_dead(ped) or yes("PED::IS_PED_INCAPACITATED", ped) or yes("PED::IS_PED_FATALLY_INJURED", ped)
            or (yes("PED::WAS_PED_KNOCKED_OUT", ped) and yes("PED::IS_PED_RAGDOLL", ped))
    end

    -- ---------------------------------------------------------------------
    -- Who attacked the officer: a reason for the arrest (arrest_justified, career.luau)
    -- ---------------------------------------------------------------------
    local attackers: { [string]: boolean } = {}
    local attackers_n = 0
    local function attacker(ped: string)
        if attackers[ped] then return end
        if attackers_n >= 60 then attackers, attackers_n = {}, 0 end
        attackers[ped], attackers_n = true, attackers_n + 1
        log("fight: attacked by " .. tostring(ped))
    end

    -- around = the people near the officer, a few times a second
    function V.watch_attackers(me: string, around: { string })
        for _, h in around do
            if h ~= me and not attackers[h] and valid(h) and not is_dead(h) and dist_between(me, h) <= 40 then
                local ok, fighting = call("PED::IS_PED_IN_COMBAT", "h,h->b", h, me)
                if ok and fighting == true and not M.is_cop_quiet(h) then attacker(h) end
            end
        end
        local s = M.stop()
        if s ~= nil and s.armed ~= nil and s.armed.fight then attacker(s.driver) end
        if V.shootout ~= nil then
            for _, actor in V.shootout.actors do
                if actor.team ~= 3 and actor.ped ~= nil then attacker(actor.ped) end
            end
        end
    end

    -- ---------------------------------------------------------------------
    -- Clips
    -- ---------------------------------------------------------------------
    -- ScriptedAnimParams as in controles/command.luau, here also 10 = where in the clip it starts (0 to 1) and 14 = its speed;
    -- speed 0 holds that very pose
    local function play(ped: string, clip: number, ms: number, from: number, speed: number): boolean
        local p = buffer.create(0x90)
        buffer.writeu32(p, 0x08, C.PRONE_DICT)
        buffer.writeu32(p, 0x0C, clip)
        buffer.writef32(p, 0x10, from)
        buffer.writef32(p, 0x14, speed)
        buffer.writef32(p, 0x18, 1)
        buffer.writef32(p, 0x20, 0.125)
        buffer.writef32(p, 0x24, 0.125)
        buffer.writei32(p, 0x28, ms)
        buffer.writef32(p, 0x50, -1)
        return V.ai("prone", "TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,sbuf->", ped, p)
    end

    local function lie_still(ped: string): boolean
        return play(ped, C.PRONE_VIC, -1, C.PRONE_HOLD_S * 1000 / C.PRONE_MS, 0)
    end

    local function bone(ped: string, name: number): (number?, number?, number?)
        local ok, index = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, name)
        if not ok or type(index) ~= "number" or index <= 0 then return nil end
        local good, x, y, z = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, index)
        if not good or type(x) ~= "number" then return nil end
        return x, y, z
    end

    local function angle(a: number): number -- to -pi .. pi
        return (a + math.pi) % (2 * math.pi) - math.pi
    end

    -- where the body lies and which way its head points: it must not turn round when the clip takes over
    local function lying(ped: string): (number?, number?, number?, number?)
        local px, py, pz = bone(ped, C.BONE_PELVIS)
        if px == nil then px, py, pz = pos(ped) end
        local hx, hy = bone(ped, C.BONE_HEAD)
        local h: number? = nil
        if px ~= nil and hx ~= nil and ((hx :: number) - (px :: number)) ^ 2 + ((hy :: number) - (py :: number)) ^ 2 > 0.04 then
            h = math.atan2(-((hx :: number) - (px :: number)), (hy :: number) - (py :: number)) -- radians
        else
            local ok, v = call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
            h = if ok and type(v) == "number" then v else 0
        end
        return px, py, pz, h
    end

    local function move(h: string, x: number, y: number, z: number, heading: number)
        call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, x, y, z, false, false, false, 0.0)
        call("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, angle(heading))
    end

    -- the body stays where it lies, the officer takes the place beside it
    local function place(me: string, job: any)
        local a = job.at
        local ho = a.h - C.PRONE_TURN
        move(job.ped, a.x, a.y, a.z, a.h)
        move(me, a.x - C.PRONE_SIDE * math.cos(ho) + C.PRONE_AHEAD * math.sin(ho),
            a.y - C.PRONE_SIDE * math.sin(ho) - C.PRONE_AHEAD * math.cos(ho), a.mz, ho)
    end

    local function off_place(me: string, job: any): number
        local x, y = pos(me)
        local px, py = pos(job.ped)
        local ok, ho = call("ENTITY::GET_ENTITY_HEADING", "h->f32", me)
        if x == nil or px == nil or not ok or type(ho) ~= "number" then return math.huge end
        local dx, dy = (px :: number) - (x :: number), (py :: number) - (y :: number)
        local side = dx * math.cos(ho) + dy * math.sin(ho) - C.PRONE_SIDE
        local ahead = -dx * math.sin(ho) + dy * math.cos(ho) - C.PRONE_AHEAD
        return math.sqrt(side * side + ahead * ahead)
    end

    -- alive for the game, so that the clip can run
    local function wake(ped: string)
        if is_dead(ped) then
            V.ai("resurrect", "PED::RESURRECT_PED", "h->", ped)
        else
            V.ai("wake", "PED::_REMOVE_KNOCKED_OUT_STATE", "h->", ped)
        end
        V.ai("revive", "PED::REVIVE_INJURED_PED", "h->", ped)
        local ok, full = call("ENTITY::GET_ENTITY_MAX_HEALTH", "h->i32", ped)
        V.ai("revive_hp", "ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64,b,b->", ped, if ok and type(full) == "number" and full > 0 then full else 200,
            "0x0000000000000000", "0x0000000000000000", false, false)
    end

    -- ---------------------------------------------------------------------
    -- Handcuffing
    -- ---------------------------------------------------------------------
    function V.secure_down(me: string, ped: string, r: any): boolean
        if V.securing ~= nil or not valid(ped) then return false end
        if V.release_actor ~= nil then V.release_actor(ped) end -- a shootout would delete its people at the end
        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", ped, true, true)
        if attackers[ped] then r.attacked = true end
        V.clear_weapons(ped, "arrest") -- the weapon stays with us
        call("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", me, C.UNARMED, true, 0, false, false, 0)
        V.ai("prone", "STREAMING::REQUEST_ANIM_DICT", "u32->", C.PRONE_DICT)
        V.securing = { ped = ped, r = r, stage = "load", t = 0, tries = 0 }
        log(string.format("secure: %s, dead %s", tostring(r.name), tostring(is_dead(ped))))
        return true
    end

    local function free_officer(me: string, job: any)
        if job.busy then
            job.busy = false
            if vehicle_of(me) == nil then call("TASK::CLEAR_PED_TASKS", "h,b->", me, true) end
        end
    end

    -- limp: the pose is not possible, the body stays as it fell
    local function done(me: string, job: any, limp: boolean)
        local ped, r = job.ped, job.r
        free_officer(me, job)
        V.securing = nil
        V.ai("cuffs", "PED::SET_ENABLE_HANDCUFFS", "h,b,b->", ped, true, false)
        if not limp then lie_still(ped) end
        if V.cuff_props ~= nil then V.cuff_props[ped] = { t = 0, lying = true } end
        log("secure: done" .. (if limp then ", without the pose" else ""))
        table.insert(V.secured, { ped = ped, name = r.name, case = M.judge({ record = r, driver = ped, vehicle = ped, foot = true }),
            blip = M.mark(ped), limp = limp, poll = 0 })
        hint("ARRESTATION", r.name .. " est menotte au sol. Appelez une ambulance par radio : le transport de detenus ne prend pas les blesses.", 9)
    end

    local function update_securing(me: string, dt: number)
        local job = V.securing
        if job == nil then return end
        local ped = job.ped
        if not valid(ped) then
            log("secure: the person is gone")
            free_officer(me, job)
            V.securing = nil
            return
        end
        job.t += dt
        if job.busy then -- the officer's clip must not be replaced, the two bodies must not push each other
            for _, h in C.ARREST_BLOCK do
                call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true)
            end
            V.ai("apart", "ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", me, ped, true)
        end
        if job.stage == "load" then
            local ok, loaded = call("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", C.PRONE_DICT)
            if ok and loaded == true then
                local x, y, z, h = lying(ped)
                local _, _, mz = pos(me)
                if x == nil or mz == nil then
                    done(me, job, true)
                    return
                end
                -- a person's own height is the one of somebody standing there
                local level = math.abs((z :: number) + 0.85 - (mz :: number)) <= 0.6
                job.at = { x = x, y = y, z = if level then mz else (z :: number) + 0.85, h = h, mz = mz }
                job.alone = not level or is_dead(me) or vehicle_of(me) ~= nil or dist_between(me, ped) > 4
                job.stage, job.t = "wake", C.WAKE_AGAIN_S
            elseif job.t > C.PRONE_LOAD_S then
                log("secure: the clip did not load")
                done(me, job, true)
            end
        elseif job.stage == "wake" then
            if job.t >= C.WAKE_AGAIN_S then
                if job.tries >= C.WAKE_TRIES then
                    log("secure: the game keeps the person dead")
                    done(me, job, true)
                    return
                end
                job.t, job.tries = 0, job.tries + 1
                wake(ped)
            end
            if not is_dead(ped) then -- in the same tick: into the first pose of the clip, flat on the ground
                V.keep_driver(ped, true)
                call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
                play(ped, C.PRONE_VIC, -1, 0, 0)
                job.stage, job.t, job.tries, job.busy = "place", 0, 0, not job.alone
                if job.alone then move(ped, job.at.x, job.at.y, job.at.z, job.at.h) else place(me, job) end
            end
        elseif job.stage == "place" then
            if not job.alone and off_place(me, job) > 0.08 and job.tries < C.PRONE_PLACE_TRIES then
                job.tries += 1
                place(me, job)
                return
            end
            if not job.alone and off_place(me, job) > 0.25 then
                log(string.format("secure: no room beside the body (%.2f m off)", off_place(me, job)))
                free_officer(me, job)
                job.alone = true
            end
            play(ped, C.PRONE_VIC, C.PRONE_MS, 0, 1)
            if not job.alone then play(me, C.PRONE_ATT, C.PRONE_MS, 0, 1) end
            job.stage, job.t = "cuff", 0
            log("secure: clip started, officer " .. tostring(not job.alone))
        elseif job.stage == "cuff" then
            if job.t >= C.PRONE_FREE_S or is_dead(me) then free_officer(me, job) end
            if is_dead(ped) then
                done(me, job, true)
            elseif job.t >= C.PRONE_HOLD_S then
                done(me, job, false)
            end
        end
    end

    -- ---------------------------------------------------------------------
    -- On the ground in handcuffs
    -- ---------------------------------------------------------------------
    local function let_go(e: any)
        M.unmark(e.blip)
        if V.cuff_props ~= nil and V.cuff_props[e.ped] ~= nil then V.uncuff_ped(e.ped) end
        if valid(e.ped) then M.no_longer_needed(e.ped) end
    end

    local function update_secured(me: string, dt: number)
        for i = #V.secured, 1, -1 do
            local e = V.secured[i]
            e.poll += dt
            if e.poll >= 1 then
                e.poll = 0
                if not valid(e.ped) then
                    log("secured: the person is gone")
                    let_go(e)
                    table.remove(V.secured, i)
                elseif not e.coming and dist_between(me, e.ped) > C.SECURED_LEFT_M then
                    let_go(e)
                    table.remove(V.secured, i)
                    V.change_rep(-6, "laisse une personne blessee sans ambulance")
                elseif not e.loading and not e.limp then
                    if is_dead(e.ped) then
                        e.limp = true
                    else
                        local ok, still = call("ENTITY::IS_ENTITY_PLAYING_ANIM", "h,u32,u32,i32->b", e.ped, C.PRONE_DICT, C.PRONE_VIC, 1)
                        if ok and still == false then lie_still(e.ped) end -- pushed out of the pose
                    end
                end
            end
        end
    end

    function V.is_secured(ped: string): boolean
        for _, e in V.secured do
            if e.ped == ped then return true end
        end
        return V.securing ~= nil and V.securing.ped == ped
    end

    -- the one an ambulance called here comes for
    function V.next_patient(me: string): any
        local best, best_d = nil, C.PATIENT_M
        for _, e in V.secured do
            if not e.coming and valid(e.ped) then
                local d = dist_between(me, e.ped)
                if d <= best_d then best, best_d = e, d end
            end
        end
        return best
    end

    -- the ambulance has them
    function V.patient_taken(e: any)
        local i = table.find(V.secured, e)
        if i ~= nil then table.remove(V.secured, i) end
        if V.cuff_props ~= nil and V.cuff_props[e.ped] ~= nil then V.uncuff_ped(e.ped) end
        M.book(e)
    end

    -- every tick on duty
    function V.update_downed(me: string, dt: number)
        update_securing(me, dt)
        update_secured(me, dt)
    end

    -- off duty, or the script unloads
    function V.leave_downed(me: string?)
        if V.securing ~= nil then
            if me ~= nil then free_officer(me, V.securing) end
            if valid(V.securing.ped) then M.no_longer_needed(V.securing.ped) end
            V.securing = nil
        end
        for _, e in V.secured do let_go(e) end
        table.clear(V.secured)
    end
end
