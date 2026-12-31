-- @sans-script-principal
-- Les traces d'une fusillade : armes, douilles la ou l'on a tire, une photo ; chacune va dans le sac de preuves.
local T = require("vise_test")

local function world()
    local w: any = { at = { me = { 0, 0, 1 }, a = { 20, 0, 1 }, b = { 26, 3, 1 } }, hints = {}, seized = {}, xp = 0, calls = {}, on = true }
    local C: any = { SEARCH_SCENARIO = 1 }
    local V: any = { ai = function(_, n) table.insert(w.calls, n) return true end, seize = function(l, r, id) table.insert(w.seized, l[1].id); T.equal({ r, id }, { nil, "s1" }) end,
        open_scene = function(n) w.total = n; return "s1" end, end_shootout = function(done) w.over = done end,
        show_finds = function(o) w.shown = o end }
    w.C, w.V = C, V
    require("vcpdfr/missions/crime_scene")({ C = C, V = V, log = function() end, hint = function(_, t) table.insert(w.hints, t) end,
        call = function(n, _, _, _, _, bx, by)
            table.insert(w.calls, n)
            if n == "GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD" then buffer.writef32(bx, 0, 0.5); buffer.writef32(by, 0, 0.6); return true, w.on end
            return true
        end,
        valid = function(h) return w.at[h] ~= nil end, pos = function(h) local p = w.at[h]; return p[1], p[2], p[3] end,
        vehicle_of = function() return w.inside end, is_dead = function() return false end, add_xp = function(n) w.xp += n end })
    function w.run(s) for _ = 1, math.ceil(s / 0.1 - 0.001) do V.update_crime_scene("me", 0.1) end end
    function w.kinds() local o = {}; for _, p in V.crime_scene.points do o[p.kind] = (o[p.kind] or 0) + 1 end return o end
    return w, V, C
end

T.test("scene: armes des suspects, douilles des tirs, une photo, sans se superposer", function()
    local w, V, C = world()
    V.start_crime_scene({ "parti" })
    T.equal(V.crime_scene, nil, "personne au sol, rien a relever")
    for _, x in { 0, 1, 2, 12, 14, 24 } do w.at.me[1] = x; V.note_shot("me") end
    T.equal(#V.shots, 3, "un tir a cote du precedent compte pour la meme douille")
    V.start_crime_scene({ "a", "b", "parti" })
    T.equal(w.kinds(), { gun = 2, casings = C.TRACE_CASINGS, photo = 1 })
    local pts = V.crime_scene.points
    for i, p in pts do
        T.equal(p.n, i)
        for j = i + 1, #pts do T.truthy((p.x - pts[j].x) ^ 2 + (p.y - pts[j].y) ^ 2 > 0.3, i .. "/" .. j) end
    end
end)

T.test("scene: chaque trace relevee va au sac, la derniere ferme la scene", function()
    local w, V, C = world()
    V.start_crime_scene({ "a" })
    local n = #V.crime_scene.points
    for i, p in table.clone(V.crime_scene.points) do
        w.at.me = { p.x + 0.4, p.y, 1 }
        local got = V.trace_in_reach("me")
        T.equal(got.n, p.n)
        T.truthy(V.take_trace("me"))
        T.equal(V.trace_in_reach("me"), nil, "une a la fois")
        w.run((if p.kind == "photo" then C.PHOTO_S else C.TRACE_WORK_S) + 0.1)
        T.equal({ #w.seized, w.shown.items[1].trace }, { i, true } :: any)
    end
    T.equal({ V.crime_scene == nil, w.over, #w.seized, w.total }, { true, true, n, n } :: any)
    T.equal(w.hints[#w.hints], "Toutes les traces sont relevees.")
end)

T.test("scene: s'eloigner interrompt, partir laisse la place a la police scientifique", function()
    local w, V = world()
    V.start_crime_scene({ "a" })
    local p = V.crime_scene.points[1]
    w.at.me = { p.x, p.y, 1 }
    V.take_trace("me")
    w.run(0.5)
    w.at.me = { p.x + 6, p.y, 1 }
    w.run(0.2)
    T.equal({ V.taking, #w.seized, p.done }, { nil, 0 } :: any)
    w.at.me = { 400, 0, 1 }
    w.run(0.1)
    T.equal({ V.crime_scene == nil, w.over }, { true, false })
    T.equal(w.hints[#w.hints], "La police scientifique prend le relais.")
end)

T.test("scene: reperes numerotes a l'ecran, viseur et flash pour la photo", function()
    local w, V, C = world()
    local pictures, texts, rects = 0, {}, {}
    V.UI = { draw = { width = function() return 1920 end, height = function() return 1080 end, rect = function(x, y, rw, rh, c) table.insert(rects, { rw, rh, c[4] }) end } }
    V.picture, V.put = function() pictures += 1 end, function(t) table.insert(texts, t) end
    V.draw_crime_scene()
    w.at.me = { 18, 0, 1 }
    V.start_crime_scene({ "a" })
    w.run(0.1)
    V.draw_crime_scene()
    T.equal({ pictures, texts }, { 3, { "1", "2", "3" } } :: any)
    w.on = false
    w.run(0.1)
    V.draw_crime_scene()
    T.equal(pictures, 3, "derriere soi, rien")
    local photo = V.crime_scene.points[3]
    w.at.me = { photo.x, photo.y, 1 }
    V.take_trace("me")
    V.draw_crime_scene()
    T.equal(#rects, 8)
    w.run(C.PHOTO_FLASH_S + 0.1)
    V.draw_crime_scene()
    T.equal({ rects[#rects][1], rects[#rects][2] }, { 1920, 1080 })
end)
