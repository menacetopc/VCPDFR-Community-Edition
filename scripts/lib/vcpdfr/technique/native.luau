-- VCPDFR: weapons, items and uniforms.
--   weapons and items  VISE gives them (VISE::_GIVE_ITEM_TO_PED), no plugin of ours is needed
--   vcpdfr_gear.asi    the three things VISE cannot do: a uniform on the player's own body, the SWAT parts on the Duke 556,
--                      and a weapon straight into the inventory of Jason or Lucia (plugins-source/vcpdfr_gear)
-- The plugin is asked with events and answers each request once, with the same number (docs/PLUGINS.md). Without it the mod
-- goes on: the uniform is not put on, the rifle keeps its standard parts. Log prefix: "native:".

return function(M: any)
    local C: any, V: any = M.C, M.V
    local log, call, valid, pos, dist_between = M.log, M.call, M.valid, M.pos, M.dist_between
    local is_cop_quiet = M.is_cop_quiet
    local hint = M.hint

    -- Verified weapon keys (vise-menu kCuratedWeaponKits, 1.0.2.1).
    C.NATIVE_WEAPONS = {
        pistol = { key = 0x5875B5DC, name = "Klose K17", ammo = 120 },
        smg = { key = 0x9B877501, name = "Vom Feuer VF5", ammo = 250 },
        shotgun = { key = 0x2E40179C, name = "Girardi AZ1200", ammo = 80 },
        knife = { key = 0x4969611C, name = "Combat Knife", ammo = 1 },
        -- Research Library keys (Kerosene + ViceHook lists), untested in game. The Duke 556 is the game's M4.
        rifle = { key = 0x298D4E30, name = "Duke 556", ammo = 240 },
        baton = { key = 0x304358ED, name = "Baton", ammo = 1 },
        -- the script give refuses it for Jason and Lucia: it goes through the inventory (vcpdfr_gear)
        taser = { key = 0xF591E1D5, name = "Coil Shocker", ammo = 20, via = "inv" },
        flashlight = { key = 0xEBA4BBDE, name = "Flashlight", ammo = 1 }, -- the game's own, from the tools of vise-menu
    }
    C.NATIVE_GIVE_TIMEOUT_S = 8
    C.ACQUIRE_WAIT_S = 2.5 -- not in the inventory by then: the normal give

    V.native_seq = 0 -- number of the last request to the plugin
    V.native_jobs = {} :: { any }
    V.native_fights = {} :: { any }
    C.NATIVE_FIGHT_S = 5.0

    -- HAS_PED_GOT_WEAPON alone misses some weapons. vise-menu accepts either one,
    -- so do we (2026-12-12).
    local function owns_weapon(ped: string, key: number): boolean
        local ok, has = call("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", ped, key, 0, false)
        if ok and has == true then
            return true
        end
        local okc, carry = call("WEAPON::IS_PED_CARRYING_WEAPON", "h,u32->b", ped, key)
        return okc and carry == true
    end

    local function ask(event: string, request: any): number
        V.native_seq += 1
        request.seq = V.native_seq
        vise.events.emit(event, request)
        return V.native_seq
    end

    -- What VISE's give does with the weapon that is already in that place.
    C.GIVE_FIT = { keep = 0, drop = 1, swap = 2, store = 3 }
    C.GIVE_RETRY_S = 5.0 -- VISE takes no give until a script of the game runs
    V.give_queue = {} :: { any }

    local function vise_give(ped: string, item: number, count: number, fit: string): boolean
        local ok, taken = call("VISE::_GIVE_ITEM_TO_PED", "h,u32,i32,i32->i32", ped, item, count, C.GIVE_FIT[fit] or C.GIVE_FIT.swap)
        return ok and taken == 1
    end

    -- asked again each tick until VISE takes it
    local function give(ped: string, item: number, count: number, fit: string)
        if not vise_give(ped, item, count, fit) then
            table.insert(V.give_queue, { ped = ped, item = item, count = count, fit = fit, t = 0.0 })
        end
    end

    local function give_tick(dt: number)
        for i = #V.give_queue, 1, -1 do
            local g = V.give_queue[i]
            g.t += dt
            if not valid(g.ped) or vise_give(g.ped, g.item, g.count, g.fit) then
                table.remove(V.give_queue, i)
            elseif g.t >= C.GIVE_RETRY_S then
                log(string.format("native: the game did not take item %08X", g.item))
                table.remove(V.give_queue, i)
            end
        end
    end

    -- VISE::_CREATE_PED. 1 = asked for, 0 = refused; the ped is found by its model afterwards.
    -- tracked (optional): also gives a request number for V.created_ped, nil on a VISE without it.
    function V.create_ped(model: string, x: number, y: number, z: number, heading: number, tracked: boolean?): (number, number?)
        if tracked then
            local ok, req = pcall(vise.native.call, "VISE::_CREATE_PED_TRACKED", "u64,v3,f32->u32", model, x, y, z, heading)
            if ok and type(req) == "number" and req > 0 then
                return 1, req
            end
        end
        return (vise.native.call("VISE::_CREATE_PED", "u64,v3,f32->i32", model, x, y, z, heading))
    end

    -- The ped of a tracked request (nil until it is there), and true once the request is over.
    -- drop = true gives the request up. VISE holds a place for each one until it is released.
    function V.created_ped(req: number, drop: boolean?): (string?, boolean)
        local ok, state, ped = pcall(vise.native.call, "VISE::_CREATE_RESULT", "u32->i32,h", req)
        if ok and state == 1 and not drop then
            return nil, false
        end
        pcall(vise.native.call, "VISE::_CREATE_RELEASE", "u32->", req)
        return if ok and state == 2 and valid(ped) then ped else nil, true
    end

    -- Put a weapon into a ped's inventory. Returns false if there is nothing to do.
    -- opts (all optional): fight = true -> the ped attacks `target` (default: the officer) for C.NATIVE_FIGHT_S seconds
    -- fit: "swap" (default) throws out what is in the weapon's carry class, "keep" only takes a free place.
    -- once armed; target = ped handle; on_done = function(has) called once the weapon is there (or the wait ran out).
    -- hold = true: the fight goes on until the target is down (no new order, no new weapon every few seconds).
    -- timeout = seconds to wait (default C.NATIVE_GIVE_TIMEOUT_S); with it the weapon is not taken in hand blindly.
    function V.native_give(ped: string, id: string, opts: any?): boolean
        opts = opts or {}
        local w = C.NATIVE_WEAPONS[id]
        if w == nil or not valid(ped) then
            return false
        end
        if owns_weapon(ped, w.key) then
            log("native: ped already has " .. w.name)
            table.insert(V.native_jobs, { ped = ped, id = id, t = 0.0, fight = opts.fight == true, target = opts.target, on_done = opts.on_done, seconds = opts.seconds, timeout = opts.timeout, hold = opts.hold })
            return true
        end
        local job = { ped = ped, id = id, t = 0.0, fight = opts.fight == true, target = opts.target, on_done = opts.on_done, seconds = opts.seconds, timeout = opts.timeout, hold = opts.hold, fit = opts.fit or "swap" } :: any
        if w.via == "inv" and V.story_ped == nil then -- an officer body takes the normal give
            job.acquire, job.acquire_t = ask("vcpdfr.gear.acquire", { ped = M.hex(ped), item = string.format("%08X", w.key), ammo = w.ammo }), 0.0
        else
            give(ped, w.key, 1, job.fit)
        end
        table.insert(V.native_jobs, job)
        log("native: give " .. w.name .. (if job.acquire ~= nil then " through the inventory" else ""))
        return true
    end

    -- A plain inventory item; takes a free place only. qty: counted items (consumables) only
    function V.native_item(ped: string, item: number, qty: number?)
        give(ped, item, qty or 1, "keep")
        log(string.format("native: give item %08X", item))
    end

    -- The uniform on the player's own body: dst = a copy of the player as they are now, own = their own clothes (says what
    -- is body), src = a copy of an officer (the clothes). The plugin reads beside the game: 0.2 s, more on a slow PC.
    C.UNIFORM_ANSWER_S = 4.0
    C.UNIFORM_TRIES = 2
    V.uniform_pending = nil :: any -- { seq, t, job, try }
    function V.native_uniform(own: number, dst: number, src: number, pieces: string?)
        local job = { own = own, dst = dst, src = src, pieces = pieces or "" }
        V.uniform_sure = false -- true once the plugin says the uniform is in the copy
        V.uniform_pending = { seq = ask("vcpdfr.gear.uniform", table.clone(job)), t = 0.0, job = job, try = 1 }
        log(string.format("native: uniform own %d, officer %d -> %d (request %d)", own, src, dst, V.native_seq))
    end

    -- each tick while a uniform is being put together: true once it is decided. V.uniform_sure says whether it is in the copy
    function V.uniform_ready(dt: number): boolean
        local p = V.uniform_pending
        if p == nil then
            return true
        end
        p.t += dt
        if p.t < C.UNIFORM_ANSWER_S then
            return false
        end
        if p.try < C.UNIFORM_TRIES then
            log("native: no uniform for request " .. tostring(p.seq) .. ", asking once more")
            p.seq, p.t, p.try = ask("vcpdfr.gear.uniform", table.clone(p.job)), 0.0, p.try + 1
            return false
        end
        log("native: no uniform (vcpdfr_gear.asi missing, or the game's clothes could not be read)")
        V.uniform_pending = nil
        return true
    end

    local function arm(ped: string, w: any)
        -- ammo to the maximum, then take the weapon in hand (same steps vise-menu does after a give)
        local okt, ammo_type = call("WEAPON::GET_PED_AMMO_TYPE_FROM_WEAPON", "h,u32->u32", ped, w.key)
        if okt and type(ammo_type) == "number" and ammo_type ~= 0 then
            call("WEAPON::SET_PED_AMMO_BY_TYPE", "h,u32,i32,u32->", ped, ammo_type, w.ammo, 0)
        end
        call("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", ped, w.key, true, 0, false, false, 4)
    end

    V.native_arm = function(ped: string, id: string)
        arm(ped, C.NATIVE_WEAPONS[id])
    end
    function V.native_swat_kit(ped: string): boolean
        if not valid(ped) or not owns_weapon(ped, C.NATIVE_WEAPONS.rifle.key) then
            return false
        end
        V.swat_object_fallback = false
        V.swat_weapon_pending = { seq = ask("vcpdfr.gear.weapon", { ped = M.hex(ped) }), t = 43 }
        log("native: Duke 556 SWAT parts (request " .. tostring(V.native_seq) .. ")")
        return true
    end
    function V.native_cancel_swat()
        if V.swat_weapon_pending ~= nil then
            vise.events.emit("vcpdfr.gear.weapon.cancel", {})
            V.swat_weapon_pending = nil
        end
        V.swat_object_fallback = false
    end
    if vise.events ~= nil and type(vise.events.on) == "function" then
        vise.events.on("vcpdfr.gear.uniform.done", function(payload: any)
            local p = V.uniform_pending
            if p == nil or type(payload) ~= "table" or payload.seq ~= p.seq then return end
            if payload.ok == true then
                V.uniform_pending = nil
                V.uniform_sure = true
            else
                p.t = C.UNIFORM_ANSWER_S -- could not read the outfits: next try, or the end
            end
        end)
        vise.events.on("vcpdfr.gear.acquire.done", function(payload: any)
            if type(payload) ~= "table" or payload.ok == true then return end
            for _, j in V.native_jobs do
                if j.acquire == payload.seq then j.acquire_t = C.ACQUIRE_WAIT_S end -- refused: the normal give, now
            end
        end)
        vise.events.on("vcpdfr.gear.weapon.done", function(payload: any)
            local pending = V.swat_weapon_pending
            if pending == nil or type(payload) ~= "table" or payload.seq ~= pending.seq then return end
            V.swat_weapon_pending = nil
            if payload.fitted == payload.total and payload.total == 8 then
                V.swat_object_fallback = false
                M.hint("ARMURERIE", "Duke 556 SWAT : configuration complete.", 4)
            else
                V.swat_object_fallback = V.duty_mode == "swat"
                M.hint("ARMURERIE", "Montage des accessoires sur l'arme en cours.", 5)
            end
        end)
    end
    function V.native_has(ped: string, id: string): boolean
        return owns_weapon(ped, C.NATIVE_WEAPONS[id].key)
    end

    -- Experiment (user approved 2026-12-12): the armed ped attacks the officer for a few seconds.
    -- TASK_COMBAT_PED signature is unverified; V.ai switches group "combat" off on an error.
    -- true while this ped has a fight task from us (other code must not give it new orders: the partner's follow/cover
    -- tasks overwrote the combat task, 2026-12-12: in_combat=false after 2 s, the partner only drew the gun)
    function V.native_fighting(ped: string): boolean
        for _, f in V.native_fights do
            if f.ped == ped then
                return true
            end
        end
        return false
    end

    local function start_fight(j: any, me: string, has: boolean)
        if j.on_done ~= nil then
            pcall(j.on_done, has)
        end
        if not j.fight then
            return
        end
        -- one fight task per ped: a second click only restarts the timer
        for _, f in V.native_fights do
            if f.ped == j.ped then
                f.t = 0.0
                log("native: fight already running for this ped")
                return
            end
        end
        local target = j.target or me
        if not valid(target) then
            log("native: fight target is gone")
            return
        end
        local ok = V.ai("combat", "TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", j.ped, target, 0, 16, 6000, 0)
        log("native: fight task " .. (ok and "started" or "FAILED (group combat now off)"))
        if ok then
            table.insert(V.native_fights, { ped = j.ped, target = target, t = 0.0, logged = false, dur = j.seconds, hold = j.hold })
        end
    end

    -- Controls off while a locker panel is open (not the pause menu). Action hashes as in ui_kit_game's BLOCK list, plus
    -- walking. PAD::DISABLE_CONTROL_ACTION lasts one tick: call it every tick.
    C.LOCKER_BLOCK = {
        0x4D8FB4C1, 0xFDA83190, 0x8FD015D8, 0xD27782E3, 0x7065027D, 0xB4E465B5, -- move
        0xD9D0E1C0, 0x8FFC75D6, 0xDB096B85, 0xDE794E3E, 0x06052D11, -- jump, sprint, duck, cover, dive
        0x07CE1E61, 0xF84FA74F, 0xB2F377E8, 0xE30CD707, -- attack, aim, melee, reload
        0xAC4BD4F1, 0x9469BE68, 0xD0842EDF, 0xF78D7337, -- weapon wheel, draw, next, previous
        0xCEFD9220, 0xB73BCA77, 0xF19BE385, 0x7DCA9C75, 0x4CF871D0, 0x972F8D1E, -- enter, context, talk, phone, character
        0x7F8D09B8, 0x9959A6F0, -- camera
    }
    function V.block_controls()
        for _, h in C.LOCKER_BLOCK do
            call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, false)
        end
    end

    -- Weapon store close-up: the officer takes the selected weapon in hand, the camera moves up to the hand.
    -- The store panel calls V.closeup(id) every tick it is open; silence ends the close-up (any way it closed).
    -- A weapon shown but not carried is taken away again by handing out the loadout anew.
    local CLOSE_LONG = { shotgun = true, smg = true, rifle = true, baton = true }
    local close: any = nil
    local want_id: string? = nil
    local want_age = 1.0
    V.closeup_live = false -- the store leaves a window in its backdrop
    V.closeup_dirty = false -- a buy or equip in the store: hand out the loadout when it closes

    function V.closeup(id: string)
        want_id, want_age = id, 0.0
    end

    local function camera_off(cam: any)
        call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, true, 600, true, false, 0)
        call("CAMERA::SET_CAM_ACTIVE", "i32,b->", cam, false)
        call("CAMERA::DESTROY_CAM", "i32,b->", cam, false)
    end


    -- a script array: count at +0x08, stride at +0x10, items from +0x28
    function V.part_array(hash: number): buffer
        local a = buffer.create(0x30)
        buffer.writeu32(a, 0x08, 1)
        buffer.writeu32(a, 0x10, 4)
        buffer.writeu32(a, 0x28, hash)
        return a
    end


    local function held_weapon(me: string): string?
        local ok, gun = call("WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX", "h,i32->h", me, 0)
        return if ok and valid(gun) then gun else nil
    end

    -- The store takes the real weapon object (with its parts) out of the hand and freezes it in the air in front of
    -- the officer. On close the loadout is handed out anew, which replaces it.
    -- the place: ahead of the officer at chest height; fx, fy = the way the officer faces
    local function float_spot(me: string): any
        local ok_p, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true)
        local ok_f, fx, fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", me)
        if not (ok_p and ok_f) then
            return nil
        end
        return { x = x + fx * 1.8, y = y + fy * 1.8, z = z + 0.35, fx = fx, fy = fy }
    end

    -- broadside: the barrel (the model's X axis) along the officer's forward
    local function float_weapon(gun: string, a: any)
        call("ENTITY::DETACH_ENTITY", "h,b,b->", gun, false, false)
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", gun, true)
        call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", gun, a.x, a.y, a.z, false, false, false, 0.0)
        call("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", gun, 0.0, 0.0, math.atan2(-a.fx, a.fy) + math.pi / 2, 2, true) -- radians
    end

    -- to the officer's right of the weapon, looking left at it; the pitch puts it into the design's window
    local function float_view(a: any, long: boolean): (number, number, number, number, number)
        local far, along = if long then 1.15 else 0.58, if long then -0.08 else 0.0 -- from screenshots
        local x = a.x + a.fx * along + a.fy * far
        local y = a.y + a.fy * along - a.fx * far
        return x, y, a.z, -0.115, math.atan2(a.fy, a.fx)
    end

    function V.update_closeup(me: string, dt: number)
        -- a reload with the camera up leaves it behind: its handle is in storage
        if close == nil then
            local left = vise.storage.get("closeup_cam")
            if type(left) == "number" and left > 0 then
                camera_off(left)
                vise.storage.set("closeup_cam", 0)
                log("closeup: removed the camera of an earlier load")
            end
        end
        want_age += dt
        if want_id == nil or want_age > 0.5 then -- the store is closed
            if close ~= nil then
                if close.cam ~= nil then
                    camera_off(close.cam)
                    vise.storage.set("closeup_cam", 0)
                end
                for h in close.hidden or {} do -- an object the game uses again must not stay invisible
                    if valid(h) then
                        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
                    end
                end
                -- off duty the weapons are gone already and must stay gone
                if (close.gave or close.gun ~= nil or V.closeup_dirty) and M.on_duty() then
                    V.request_loadout()
                end
                close, V.closeup_live, V.closeup_dirty = nil, false, false
                V.closeup_gun, V.closeup_gun_id = nil, nil
                log("closeup: done")
            end
            want_id = nil
            return
        end
        if close == nil then
            close = { id = "", t = 0.0, gave = false }
        end
        local v = close
        if v.id ~= want_id then
            v.id, v.t, v.asked, v.armed = want_id, 0.0, false, 0
        end
        v.t += dt
        if v.t > 0.35 then -- not for every card scrolled past
            if V.native_has(me, v.id) then
                -- twice: a late give of the card before may have taken the hand
                if v.armed == 0 or (v.armed == 1 and v.t > 1.8) then
                    V.native_arm(me, v.id)
                    v.armed += 1
                end
            elseif not v.asked then
                v.asked, v.gave = true, true
                V.native_give(me, v.id, {}) -- "swap": only one weapon of a carry class fits
            end
        end
        if v.anchor == nil then
            if v.t < 1.0 then
                return -- time to draw the weapon
            end
            v.anchor = float_spot(me)
            if v.anchor == nil then
                return
            end
        end
        local long = CLOSE_LONG[v.id] == true
        local x, y, z, pitch, yaw = float_view(v.anchor, long)
        if v.cam == nil then
            local ok, cam = call("CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32",
                C.SHOW_CAM_HASH, x, y, z, pitch, 0.0, yaw, 45.0, true, 2)
            if not ok or type(cam) ~= "number" or cam <= 0 then
                return
            end
            v.cam = cam
            vise.storage.set("closeup_cam", cam)
            call("CAMERA::SET_CAM_ACTIVE", "i32,b->", cam, true)
            call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, true, 800, true, false, 0)
            V.closeup_live = true
        else
            call("CAMERA::SET_CAM_COORD", "i32,v3,b->", v.cam, x, y, z, false)
            call("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", v.cam, pitch, 0.0, yaw, 2, false)
        end
        local gun = held_weapon(me)
        -- once detached the game may not report it as held any more: keep the handle and keep placing it
        if gun ~= nil and v.gun ~= gun then
            -- the weapon of the card before, if the game left it hanging there
            if v.gun ~= nil and valid(v.gun) then
                call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", v.gun, false)
                v.hidden = v.hidden or {}
                v.hidden[v.gun] = true
                log("closeup: the weapon before is still there, hidden")
            end
            v.gun = gun
            V.closeup_gun, V.closeup_gun_id = gun, v.id
            -- the game may hand back an object an earlier card hid
            call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", gun, true)
            if v.hidden then
                v.hidden[gun] = nil
            end
            if V.fit_mods ~= nil then
                V.fit_mods(v.id, gun) -- while it is still in the hand
            end
            log("closeup: weapon taken out of the hand and floated")
        end
        if v.t > 3.0 and v.warned ~= v.id and V.closeup_gun_id ~= v.id then
            v.warned = v.id
            log("closeup: no new weapon object for " .. v.id .. ", held " .. tostring(gun) .. ", shown " .. tostring(v.gun))
        end
        if v.gun ~= nil and valid(v.gun) then
            float_weapon(v.gun, v.anchor)
        end
    end

    function V.update_native(me: string, dt: number)
        local pending = V.swat_weapon_pending
        if pending ~= nil then
            pending.t -= dt
            if pending.t <= 0 then
                V.swat_weapon_pending = nil
                V.swat_object_fallback = V.duty_mode == "swat"
                M.hint("ARMURERIE", "Montage des accessoires sur l'arme en cours.", 5)
            end
        end
        give_tick(dt)
        if V.mod_tick ~= nil then
            V.mod_tick(me, dt)
        end
        local fights = V.native_fights
        for i = #fights, 1, -1 do
            local f = fights[i]
            f.t += dt
            local fighting = f.hold and valid(f.ped) and valid(f.target) and not M.is_dead(f.target) and not M.is_dead(f.ped)
            if fighting and f.t >= (f.dur or C.NATIVE_FIGHT_S) then
                f.t = 0.0
                local ok, inc = call("PED::IS_PED_IN_COMBAT", "h,h->b", f.ped, f.target)
                if not ok or inc ~= true then
                    V.ai("combat", "TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", f.ped, f.target, 0, 16, 6000, 0)
                end
            end
            local stop = (f.hold and not fighting) or not valid(f.ped) or f.t >= (f.dur or C.NATIVE_FIGHT_S)
            if valid(f.ped) and not f.logged and f.t >= 2.0 then
                f.logged = true
                local ok, inc = call("PED::IS_PED_IN_COMBAT", "h,h->b", f.ped, f.target or me)
                log("native: fight check at 2 s: in_combat=" .. tostring(ok and inc))
            end
            if stop then
                -- a held one gets his next order at once; clearing him threw the weapon out of his hand
                if valid(f.ped) and not f.hold then
                    call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", f.ped, false, false)
                end
                log("native: fight over")
                table.remove(fights, i)
            end
        end

        local jobs = V.native_jobs
        for i = #jobs, 1, -1 do
            local j = jobs[i]
            j.t += dt
            if j.acquire ~= nil then j.acquire_t += dt end
            local w = C.NATIVE_WEAPONS[j.id]
            local done = false
            if not valid(j.ped) then
                done = true
                log("native: " .. w.name .. " job dropped (ped gone)")
            else
                if owns_weapon(j.ped, w.key) then
                    arm(j.ped, w)
                    log("native: " .. w.name .. " given and armed after " .. string.format("%.1f", j.t) .. " s")
                    start_fight(j, me, true)
                    done = true
                elseif j.acquire ~= nil and j.acquire_t >= C.ACQUIRE_WAIT_S then
                    log("native: " .. w.name .. " not in the inventory, normal give")
                    j.acquire = nil
                    give(j.ped, w.key, 1, j.fit)
                elseif j.timeout ~= nil and j.t >= j.timeout then
                    log("native: " .. w.name .. " did not arrive within " .. tostring(j.timeout) .. " s")
                    start_fight(j, me, false)
                    done = true
                elseif j.t >= C.NATIVE_GIVE_TIMEOUT_S then
                    -- The check was unreliable once (2026-12-12: ped held the pistol, check said no): arm anyway.
                    arm(j.ped, w)
                    log("native: " .. w.name .. " not confirmed by HAS_PED_GOT_WEAPON after " ..
                        tostring(C.NATIVE_GIVE_TIMEOUT_S) .. " s, armed anyway")
                    start_fight(j, me, false)
                    done = true
                end
            end
            if done then
                table.remove(jobs, i)
            end
        end
    end
end
