-- VCPDFR: the traces of a shooting. When the shots are over, numbered markers show what is to be secured: the weapons of the
-- suspects, cartridge cases where shots were fired, and a photo of the scene. Each one goes into the evidence bag
-- (controles/evidence.luau). Nobody has to: whoever drives away leaves it to forensics.
-- Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.
local Items = require("vcpdfr/controles/items")

return function(M: any)
    local C: any, V: any = M.C, M.V
    local call, log, hint, valid, pos, vehicle_of, is_dead = M.call, M.log, M.hint, M.valid, M.pos, M.vehicle_of, M.is_dead

    C.TRACE_REACH_M = 1.7
    C.TRACE_SEE_M = 35 -- the markers show up to here
    C.TRACE_LEAVE_M = 130 -- further away: left to forensics
    C.TRACE_WORK_S = 1.6
    C.TRACE_GUNS, C.TRACE_CASINGS = 3, 3 -- at most
    C.PHOTO_S = 1.4
    C.PHOTO_FLASH_S = 0.75 -- the flash comes this long after raising the camera

    local NAMES = { gun = "Arme du suspect", casings = "Douilles", photo = "Photo de la scene" }

    V.crime_scene = nil -- { points = { { n, kind, x, y, z, done } } }
    V.taking = nil -- { point, t }
    V.shots = {} -- where the officer fired lately: { x, y, z, t }
    local clock = 0.0

    -- from the main script while the officer shoots
    function V.note_shot(me: string)
        local x, y, z = pos(me)
        if x == nil then return end
        for _, s in V.shots do
            if (s.x - x) ^ 2 + (s.y - (y :: number)) ^ 2 < 25 then
                s.t = clock
                return
            end
        end
        table.insert(V.shots, { x = x, y = y, z = z, t = clock })
        if #V.shots > 8 then table.remove(V.shots, 1) end
    end

    -- peds: the suspects who lie there
    function V.start_crime_scene(peds: { string })
        local points: { any } = {}
        local function add(kind: string, x: number, y: number, z: number)
            for _, p in points do -- not on top of each other
                if (p.x - x) ^ 2 + (p.y - y) ^ 2 < 1.44 then x, y = x + 1.3, y + 0.4 end
            end
            table.insert(points, { n = #points + 1, kind = kind, x = x, y = y, z = z })
        end
        local first: any = nil
        local guns = 0
        for _, ped in peds do
            if guns < C.TRACE_GUNS and valid(ped) then
                local x, y, z = pos(ped)
                if x ~= nil then
                    guns += 1
                    first = first or { x = x, y = y, z = z }
                    add("gun", x + 1.1, (y :: number) + 0.6, z :: number)
                end
            end
        end
        if first == nil then return end
        local cases = 0
        for i = #V.shots, 1, -1 do
            local s = V.shots[i]
            if cases < C.TRACE_CASINGS - 1 and clock - s.t < 240 and (s.x - first.x) ^ 2 + (s.y - first.y) ^ 2 < 90 ^ 2 then
                cases += 1
                add("casings", s.x, s.y, s.z)
            end
        end
        add("casings", first.x - 1.2, first.y - 0.9, first.z)
        add("photo", first.x - 0.6, first.y + 2.6, first.z)
        table.clear(V.shots)
        V.crime_scene = { points = points, id = V.open_scene(#points) }
        V.taking = nil
        log(string.format("crime scene: %d traces, %d weapons", #points, guns))
        hint("SCENE DE CRIME", string.format("%d traces a relever : armes, douilles et une photo.", #points), 7)
    end

    function V.trace_in_reach(me: string): (any, number)
        local best, best_d = nil, C.TRACE_REACH_M
        if V.crime_scene == nil or V.taking ~= nil or vehicle_of(me) ~= nil then return nil, math.huge end
        local x, y, z = pos(me)
        if x == nil then return nil, math.huge end
        for _, p in V.crime_scene.points do
            local d = math.sqrt((p.x - x) ^ 2 + (p.y - (y :: number)) ^ 2)
            if not p.done and d <= best_d and math.abs(p.z - (z :: number)) < 2.2 then best, best_d = p, d end
        end
        return best, best_d
    end

    function V.take_trace(me: string): boolean
        local point = V.trace_in_reach(me)
        if point == nil then return false end
        V.taking = { point = point, t = 0 }
        local x, y = pos(me)
        if point.kind ~= "photo" then
            if x ~= nil then
                call("ENTITY::SET_ENTITY_HEADING", "h,f32->", me, math.atan2(-(point.x - x), point.y - (y :: number))) -- radians
            end
            V.ai("search", "TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->", me, C.SEARCH_SCENARIO,
                math.floor(C.TRACE_WORK_S * 1000), true, 0, 0.0, false)
        end
        return true
    end

    local function done(point: any, shot: string?)
        point.done = true
        local id = if point.kind == "gun" then "pistol" else point.kind
        local entry = { id = id, name = NAMES[point.kind], illegal = false, trace = true }
        V.show_finds({ title = "SCENE DE CRIME", name = "", items = { entry }, work = 0.7 })
        V.seize({ { id = id, name = NAMES[point.kind], photo = if shot ~= "" then shot else nil } }, nil, V.crime_scene.id)
        local left = 0
        for _, p in V.crime_scene.points do
            if not p.done then left += 1 end
        end
        log(string.format("crime scene: %s secured, %d left", point.kind, left))
        if left == 0 then
            V.crime_scene = nil
            hint("SCENE DE CRIME", "Toutes les traces sont relevees.", 5)
            if V.end_shootout ~= nil then V.end_shootout(true) end
        end
    end

    local proj_x, proj_y = buffer.create(8), buffer.create(8)
    -- every tick on duty
    function V.update_crime_scene(me: string, dt: number)
        clock += dt
        local w = V.taking
        if w ~= nil then
            w.t += dt
            local x, y = pos(me)
            local photo = w.point.kind == "photo"
            if is_dead(me) or vehicle_of(me) ~= nil or x == nil or (w.point.x - x) ^ 2 + (w.point.y - (y :: number)) ^ 2 > 9 then
                V.taking = nil
                if not photo then call("TASK::CLEAR_PED_TASKS", "h,b->", me, true) end
            elseif w.t >= (if photo then C.PHOTO_S else C.TRACE_WORK_S) then
                V.taking = nil
                if not photo then call("TASK::CLEAR_PED_TASKS", "h,b->", me, true) end
                done(w.point, w.shot)
            elseif photo and w.shot == nil and w.t >= 0.25 and V.take_picture ~= nil then -- before the flash
                w.shot = V.take_picture() or ""
            end
        end
        local scene = V.crime_scene
        if scene == nil then return end
        local x, y = pos(me)
        if x == nil then return end
        local nearest, first = math.huge, nil
        for _, p in scene.points do
            p.sx = nil
            local d = math.sqrt((p.x - x) ^ 2 + (p.y - (y :: number)) ^ 2)
            if d < nearest and not p.done then nearest, first = d, p end
            if not p.done and d <= C.TRACE_SEE_M then
                local ok, on = call("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", p.x, p.y, p.z - 0.6, proj_x, proj_y)
                if ok and on == true then
                    local sx, sy = buffer.readf32(proj_x, 0), buffer.readf32(proj_y, 0)
                    if sx > 0.01 and sx < 0.99 and sy > 0.01 and sy < 0.99 then p.sx, p.sy, p.d = sx, sy, d end
                end
            end
        end
        scene.nearest = first
        if nearest > C.TRACE_LEAVE_M then
            V.crime_scene = nil
            hint("SCENE DE CRIME", "La police scientifique prend le relais.", 5)
            if V.end_shootout ~= nil then V.end_shootout(false) end
        end
    end

    function V.leave_crime_scene()
        V.crime_scene, V.taking = nil, nil
        table.clear(V.shots)
    end

    -- the numbered markers, and the camera while a photo is taken
    function V.draw_crime_scene()
        local Draw = V.UI.draw
        local W, H = Draw.width(), Draw.height()
        if V.crime_scene ~= nil then
            for _, p in V.crime_scene.points do
                if not p.done and p.sx ~= nil then
                    local size = 58 - 30 * math.clamp((p.d - 3) / 25, 0, 1)
                    local x, y = p.sx * W, p.sy * H
                    V.picture(Items.picture("marker"), x - size / 2, y - size / 2, size, size, { 255, 255, 255, 0.95 })
                    V.put(tostring(p.n), x - size * 0.09, y - size * 0.2, size * 0.36, "bold", { 20, 20, 20, 1 }, "center")
                end
            end
        end
        local w = V.taking
        if w ~= nil and w.point.kind == "photo" then
            local white, m, l = { 255, 255, 255, 0.9 }, 0.12, 60
            for _, c in { { m, m, 1, 1 }, { 1 - m, m, -1, 1 }, { m, 1 - m, 1, -1 }, { 1 - m, 1 - m, -1, -1 } } do -- the corners of the viewfinder
                local x, y = c[1] * W, c[2] * H
                Draw.rect(if c[3] > 0 then x else x - l, y, l, 4, white)
                Draw.rect(x, if c[4] > 0 then y else y - l, 4, l, white)
            end
            local flash = w.t - C.PHOTO_FLASH_S
            if flash >= 0 then Draw.rect(0, 0, W, H, { 255, 255, 255, math.clamp(0.95 - flash / 0.5, 0, 0.95) }) end
        end
    end
end
