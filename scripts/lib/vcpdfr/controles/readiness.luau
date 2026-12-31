-- VCPDFR: the step between talking and drawing, and the flashlight.
-- Hand on the holster: one press, and the officer's right hand rests on the holster while everything else goes on. People see it:
-- most show their hands, a nervous one gets more nervous, an armed one gives up or draws. Doing it to harmless people costs
-- some reputation in the end.
-- Flashlight: part of the equipment (carriere/locker.luau). At night it shows what lies open in a stopped car.
-- The arm is a clip of the game, held by the right arm only, as in controles/escort.luau.
-- Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.
return function(M: any)
    local C: any, V: any = M.C, M.V
    local log, hint, call, valid, rand, pick = M.log, M.hint, M.call, M.valid, M.rand, M.pick

    C.HOLSTER_DICT, C.HOLSTER_CLIP = 0x587B440D, 0x71C21326 -- the game's officer waiting with a hand on the gun
    C.HOLSTER_MAX_SPEED = 2.8 -- faster than a walk: the hand comes off
    C.HOLSTER_SEEN_M = 12
    C.HOLSTER_SEEN_S = 1.2 -- this long near somebody before they react
    C.HOLSTER_FREE = 2 -- harmless people per shift it may be shown to without a complaint
    C.HOLSTER_REP = -1
    C.HOLSTER_GIVE_UP = 0.5 -- an armed person gives up this often, else they draw
    -- how often a person becomes cooperative, by personality
    C.HOLSTER_CALM = { polite = 0.95, chatty = 0.9, tired = 0.9, annoyed = 0.7, drunk = 0.5, cocky = 0.6, panicked = 0.35 }

    C.LAMP_M = 3.4 -- from the middle of the car
    C.LAMP_S = 1.2 -- this long at one window
    C.LAMP_FROM_H, C.LAMP_TO_H = 20, 6
    C.LAMP_OPEN = 0.65 -- what is in the car lies open this often

    local function yes(name: string, sig: string, ...: any): boolean
        local ok, v = call(name, sig, ...)
        return ok and v == true
    end

    -- ---------------------------------------------------------------------
    -- The hand
    -- ---------------------------------------------------------------------
    local hand: any = nil -- { me, t, shown }
    V.want_holster = false
    function V.hand_ready(): boolean return hand ~= nil and hand.shown == true end

    local function take_off(why: string)
        if hand == nil then return end
        local h = hand
        hand = nil
        if h.shown and valid(h.me) then call("TASK::STOP_ANIM_TASK", "h,u32,u32,f32->", h.me, C.HOLSTER_DICT, C.HOLSTER_CLIP, 0.2) end
        log("holster: hand off, " .. why)
    end
    V.drop_holster = function() take_off("cleared") end

    -- nil: possible. Else the reason; words for the player, or only for the log
    local function refusal(me: string): (string?, string?)
        if M.is_dead(me) or yes("PED::IS_PED_RAGDOLL", "h->b", me) then return "down", nil end
        if M.vehicle_of(me) ~= nil then return "vehicle", "Impossible en voiture." end
        if yes("WEAPON::IS_PED_ARMED", "h,i32->b", me, 4) then return "gun in hand", "Vous avez deja une arme en main." end
        if V.searching ~= nil or (V.escorted_by ~= nil and V.escorted_by(me) ~= nil) or next(V.cuff_want or {}) ~= nil then return "hands busy", "Vos mains sont occupees." end
        if M.speed(me) > C.HOLSTER_MAX_SPEED or yes("PED::IS_PED_JUMPING", "h->b", me) or yes("PED::IS_PED_IN_MELEE_COMBAT", "h->b", me) then return "running or fighting", nil end
        return nil, nil
    end

    local function press(me: string)
        if hand ~= nil then
            take_off("pressed again")
            return
        end
        local why, words = refusal(me)
        if why == nil and V.native_has ~= nil and not V.native_has(me, "pistol") then why, words = "no pistol", "Vous ne portez pas d'arme de poing." end
        if why == nil and not yes("STREAMING::DOES_ANIM_DICT_EXIST", "u32->b", C.HOLSTER_DICT) then why = "clip not in this game" end
        if why ~= nil then
            log("holster: not now, " .. why)
            if words ~= nil then hint("ETUI", words, 3) end
            return
        end
        call("STREAMING::REQUEST_ANIM_DICT", "u32->", C.HOLSTER_DICT)
        hand = { me = me, t = 0, shown = false, near = 0 }
    end

    local function hold(me: string, dt: number)
        local h = hand
        h.t += dt
        local why = if h.me ~= me then "another body" else (refusal(me))
        if why ~= nil then
            take_off(why)
            return
        end
        if not h.shown then
            if yes("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", C.HOLSTER_DICT) then
                V.play_arm(me, C.HOLSTER_DICT, C.HOLSTER_CLIP, 0, 1)
                h.shown, h.t = true, 0
                log("holster: hand on it")
            elseif h.t > 3 then
                take_off("the clip did not load")
            end
        elseif h.t > 1 then
            h.t = 0
            if not yes("ENTITY::IS_ENTITY_PLAYING_ANIM", "h,u32,u32,i32->b", me, C.HOLSTER_DICT, C.HOLSTER_CLIP, 1) then
                h.again = (h.again or 0) + 1
                if h.again > 3 then
                    take_off("the game stopped the clip")
                else
                    V.play_arm(me, C.HOLSTER_DICT, C.HOLSTER_CLIP, 0, 1)
                end
            end
        end
    end

    -- ---------------------------------------------------------------------
    -- What the other one makes of it, once per stop
    -- ---------------------------------------------------------------------
    local function wanted_for(r: any): boolean
        return r.warrant == true or r.stolen == true or r.evaded == true or r.crime_arrest == true or r.carry ~= nil or r.contraband ~= nil or V.is_armed(r)
    end
    local function says(s: any, text: string) hint(string.upper(s.record.name), "(" .. text .. ")", 4) end

    local function react(s: any)
        local r = s.record
        s.hand_seen = true
        if V.defies(s) then return end -- about to do something, or doing it: too late for a warning
        local persona = if V.persona_of ~= nil then V.persona_of(r) else "polite"
        local on_foot = s.foot or s.driver_out
        local what
        if V.is_armed(r) then
            if rand() < C.HOLSTER_GIVE_UP then
                what = "gives up"
                s.compliant, s.armed, s.armed_done = true, nil, true
                says(s, "voit votre main, montre lentement les siennes : \"Je suis arme. Ne tirez pas.\"")
            else
                what = "draws" -- you had your hand there already: a moment more than usual
                if on_foot then
                    s.surprise = { what = "gun", t = 3 }
                else
                    s.armed_done = false
                    s.armed = { wait = 3, fight = true, warned = false, t = 0, sure = true }
                end
                says(s, "regarde votre main, puis la sienne disparait")
            end
        elseif rand() < (C.HOLSTER_CALM[persona] or 0.8) then
            what = "calm"
            s.compliant = true
            says(s, pick({ "garde les mains bien visibles", "hoche la tete et ne bouge plus", "pose les mains bien en vue" }))
        elseif persona == "panicked" and on_foot and wanted_for(r) then
            what = "runs"
            s.surprise = { what = "run", t = 1.5 }
            says(s, "respire vite et regarde autour")
        elseif persona == "cocky" or persona == "drunk" then
            what = "provoked"
            says(s, "\"Et maintenant, vous allez tirer ?\"")
        else
            what = "nervous"
            says(s, "tremble et n'arrive plus a repondre")
        end
        log(string.format("holster: %s (%s) %s", r.name, persona, what))
        if not wanted_for(r) and not (s.kind ~= nil and s.kind.high_risk) then
            local shift = V.shift
            if type(shift) == "table" then
                shift.hand_shown = (shift.hand_shown or 0) + 1
                if shift.hand_shown > C.HOLSTER_FREE then
                    hint("AFFAIRES INTERNES", "Plainte : la main sur l'arme pendant un simple controle.", 5)
                    V.change_rep(C.HOLSTER_REP, "main sur l'etui sans raison")
                end
            end
        end
    end

    -- ---------------------------------------------------------------------
    -- The flashlight at the windows of a stopped car
    -- ---------------------------------------------------------------------
    local held = buffer.create(16)
    local function lamp_in_hand(me: string): boolean
        local ok, has = call("WEAPON::GET_CURRENT_PED_WEAPON", "h,buf,i32,b->b", me, held, 0, false)
        return ok and has == true and buffer.readu32(held, 0) == C.NATIVE_WEAPONS.flashlight.key
    end
    local function dark(): boolean
        local ok, hour = call("CLOCK::GET_CLOCK_HOURS", "->i32")
        return ok and type(hour) == "number" and (hour >= C.LAMP_FROM_H or hour < C.LAMP_TO_H)
    end
    local lamp = { poll = 0.0, t = 0.0, area = nil :: string? }

    local function shine(s: any, me: string, dt: number)
        lamp.poll -= dt
        if lamp.poll > 0 then return end
        lamp.poll = 0.2
        local r = s.record
        local area = nil
        if not s.foot and s.stage == "stopped" and not r.searched and r.lamp ~= "seen" and valid(s.vehicle) and M.vehicle_of(me) == nil
            and M.dist_between(me, s.vehicle) <= C.LAMP_M and dark() and lamp_in_hand(me) then
            area = V.search_area(s, me)
        end
        if area == "trunk" or (r.areas ~= nil and area ~= nil and r.areas[area]) or (type(r.lamp) == "table" and area ~= nil and r.lamp[area]) then area = nil end
        if area == nil or area ~= lamp.area then
            lamp.area, lamp.t = area, 0
            return
        end
        lamp.t += 0.2
        if lamp.t < C.LAMP_S then return end
        lamp.area = nil
        if r.spot == nil then r.spot = pick(C.SEARCH_ORDER) end -- where it is, as in interactions.luau
        if r.lies_open == nil then r.lies_open = rand() < C.LAMP_OPEN end
        if r.contraband ~= nil and r.spot == area and r.lies_open then
            r.lamp, r.seen_area = "seen", area
            log("flashlight: seen, " .. area)
            hint("LAMPE", string.format("%s : vous voyez %s. Vous avez une raison de fouiller.", C.SEARCH_AREAS[area], r.contraband.text), 8)
        else
            r.lamp = r.lamp or {}
            r.lamp[area] = true
            hint("LAMPE", C.SEARCH_AREAS[area] .. " : rien de visible.", 3)
        end
    end

    -- every frame on duty
    function V.update_readiness(me: string, dt: number)
        if V.want_holster then
            V.want_holster = false
            press(me)
        end
        if hand ~= nil then hold(me, dt) end
        local s = M.stop()
        if s == nil or not valid(s.driver) or M.is_dead(s.driver) then return end
        shine(s, me, dt)
        if hand == nil or not hand.shown or s.hand_seen or s.compliant or s.cuffed or s.stage ~= "stopped" then return end
        if M.dist_between(me, s.driver) <= C.HOLSTER_SEEN_M then
            hand.near += dt
            if hand.near >= C.HOLSTER_SEEN_S then
                hand.near = 0
                react(s)
            end
        else
            hand.near = 0
        end
    end
end
