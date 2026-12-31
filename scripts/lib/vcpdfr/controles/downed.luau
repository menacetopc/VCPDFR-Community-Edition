-- VCPDFR: arresting somebody who is down after a fight. First Y searches (controles/search.luau), then Y arrests:
-- the person is brought round, gets handcuffs with the usual arrest (controles/command.luau) and is a prisoner like any
-- other: follows, gets into the car, is booked at the station. Dead or only knocked out makes no difference here.
-- Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.
return function(M: any)
    local C: any, V: any = M.C, M.V
    local call, log, hint, valid, dist_between, vehicle_of, is_dead = M.call, M.log, M.hint, M.valid, M.dist_between, M.vehicle_of, M.is_dead

    C.RAISE_AGAIN_S = 0.7 -- the game may need a moment; asked again this often
    C.RAISE_TRIES = 4
    C.RAISE_STEADY_S = 0.6 -- on their feet this long before the handcuffs
    C.RAISE_HEALTH = 0.6 -- of the full health: hurt, but not at the next push down again
    C.ATTACK_LOOK_M = 40

    V.raising = nil -- the arrest that has begun: { ped, r, t, tries, steady }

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
            if h ~= me and not attackers[h] and valid(h) and not is_dead(h) and dist_between(me, h) <= C.ATTACK_LOOK_M then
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

    function V.attacked_us(ped: string): boolean
        return attackers[ped] == true
    end

    -- ---------------------------------------------------------------------
    -- The arrest
    -- ---------------------------------------------------------------------
    local function raise(ped: string)
        if is_dead(ped) then
            V.ai("resurrect", "PED::RESURRECT_PED", "h->", ped)
        else
            V.ai("wake", "PED::_REMOVE_KNOCKED_OUT_STATE", "h->", ped)
        end
        V.ai("revive", "PED::REVIVE_INJURED_PED", "h->", ped)
        local ok, full = call("ENTITY::GET_ENTITY_MAX_HEALTH", "h->i32", ped)
        local hp = if ok and type(full) == "number" and full > 0 then full else 200
        V.ai("revive_hp", "ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64,b,b->", ped, math.max(101, math.floor(hp * C.RAISE_HEALTH)),
            "0x0000000000000000", "0x0000000000000000", false, false)
        call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
    end

    -- nobody else's business now: one stop at a time
    function V.may_arrest_down(): boolean
        return V.raising == nil and M.stop() == nil
    end

    function V.arrest_down(me: string, ped: string, r: any): boolean
        if not V.may_arrest_down() or not valid(ped) then return false end
        if V.release_actor ~= nil then V.release_actor(ped) end -- a shootout would delete its people at the end
        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", ped, true, true)
        V.keep_driver(ped, true)
        if attackers[ped] then r.attacked = true end
        V.raising = { ped = ped, r = r, t = 0, tries = 1, steady = 0 }
        log(string.format("arrest down: %s, dead %s", tostring(r.name), tostring(is_dead(ped))))
        V.clear_weapons(ped, "arrest") -- the weapon stays with us
        raise(ped)
        hint("ARRESTATION", r.name .. " est releve et menotte.", 5)
        return true
    end

    local function stop_raising(why: string, text: string?)
        local job = V.raising
        V.raising = nil
        log("arrest down: given up, " .. why)
        if job ~= nil and valid(job.ped) then V.keep_driver(job.ped, false) end
        if text ~= nil then hint("ARRESTATION", text, 6) end
    end

    -- every tick on duty
    function V.update_raising(me: string, dt: number)
        local job = V.raising
        if job == nil then return end
        if not valid(job.ped) then
            stop_raising("the person is gone", nil)
            return
        elseif is_dead(me) or M.stop() ~= nil then
            stop_raising("something else came up", nil)
            return
        end
        job.t += dt
        if V.ped_down(job.ped) then
            job.steady = 0
            if job.t >= C.RAISE_AGAIN_S then
                if job.tries >= C.RAISE_TRIES then
                    stop_raising("still down after " .. job.tries .. " tries", "La personne ne reprend pas connaissance.")
                    return
                end
                job.t, job.tries = 0, job.tries + 1
                raise(job.ped)
            end
            return
        end
        -- lying on the ground counts as not steady yet, but not for ever
        job.steady += if yes("PED::IS_PED_RAGDOLL", job.ped) and job.t < 4 then 0 else dt
        if job.steady >= C.RAISE_STEADY_S then
            V.raising = nil
            log(string.format("arrest down: up after try %d", job.tries))
            M.custody({ record = job.r, driver = job.ped, vehicle = job.ped, foot = true })
        end
    end
end
