-- @sans-script-principal
-- Le sac de preuves : mis sous scelles au nom de la personne, coffre, commissariat, tribunal ; rien ne se perd au redemarrage.
local T = require("vise_test")
local store = require("vcpdfr/technique/store")

local function world(keep: boolean?)
    if not keep then store.set("evidence", nil) end
    local w: any = { at = { me = { 0, -2.4, 0 }, car = { 0, 0, 0 } }, station = 500, hints = {}, xp = 0, calls = {}, court = {}, rep = 0, inside = nil, dead = {} }
    local C: any = { STATION_RADIUS_M = 30, SEARCH_SCENARIO = 1 }
    local V: any = { my_car = "car", ai = function(_, n) table.insert(w.calls, n) return true end, is_police_car = function() return true end,
        change_rep = function(n) w.rep += n end, delete_entity = function() end, show_finds = function(o) w.shown = o end,
        prosecute = function(case, pieces, scene) table.insert(w.court, { case = case, pieces = pieces, scene = scene }) end }
    w.C, w.V = C, V
    require("vcpdfr/controles/evidence")({ C = C, V = V, log = function() end, hint = function(_, t) table.insert(w.hints, t) end,
        call = function(n, _, a, b)
            table.insert(w.calls, n)
            if n == "ENTITY::GET_ENTITY_FORWARD_VECTOR" then return true, 0, 1, 0 end
            if n == "PLAYER::GET_PLAYERS_LAST_VEHICLE" then return true, "car" end
            if n == "ENTITY::IS_ENTITY_DEAD" then return true, w.dead[a] == true end
            if n == "VEHICLE::SET_VEHICLE_DOOR_OPEN" then w.door = b end
            if n == "VEHICLE::SET_VEHICLE_DOOR_SHUT" then w.door = nil end
            return false
        end,
        valid = function(h) return w.at[h] ~= nil end, pos = function(h) local p = w.at[h]; return p[1], p[2], p[3] end, vehicle_of = function() return w.inside end,
        is_dead = function(h) return w.dead[h] == true end, custody_open = function() return w.custody == true end, next_call = function() w.next = (w.next or 0) + 1 end, station_distance = function() return w.station end })
    function w.run(s) for _ = 1, math.ceil(s / 0.1 - 0.001) do V.update_evidence("me", 0.1) end end
    function w.act(what) local a = V.choose_action("me"); T.equal(a and a.what, what); return V.do_action("me") end
    return w, V, C
end
local function ids(list) local o = {}; for _, i in list do table.insert(o, i.id) end return table.concat(o, " ") end
local function case_of(r, bag) return { name = r.name, evidence = r.evidence, charges = { { text = "Possession: x", proven = true, bag = bag }, { text = "Vol", proven = true } } } end

T.test("preuves: du sac au coffre, puis au commissariat ; des points et le tribunal", function()
    local w, V, C = world()
    T.equal(V.choose_action("me"), nil)
    local r = { name = "Ana Ray" }
    V.seize({ { id = "cocaine", name = "Cocaine" }, { id = "pistol", name = "Arme de poing" } }, r)
    T.equal({ ids(V.evidence.hand), V.evidence.hand[1].who }, { "cocaine pistol", "Ana Ray" })
    T.equal(V.evidence_due(), true, "l'intervention n'est pas close")
    -- le dossier attend les preuves
    local case = case_of(r, true)
    T.equal({ V.evidence_holds(case), #w.court }, { true, 0 })
    w.act("store")
    T.equal(w.door, 5)
    T.equal(V.choose_action("me"), nil, "une chose a la fois")
    w.run(C.EVIDENCE_WORK_S + 0.1)
    T.equal({ ids(V.evidence.hand), ids(V.evidence.trunk), V.evidence.car }, { "", "cocaine pistol", "car" })
    w.run(1.4)
    T.equal(w.door, nil, "le coffre se referme")
    T.equal(V.choose_action("me"), nil, "loin du commissariat, rien a sortir")
    w.station = 25
    w.act("take")
    w.run(C.EVIDENCE_WORK_S + 0.1)
    T.equal({ ids(V.evidence.hand), #V.evidence.trunk }, { "cocaine pistol", 0 })
    T.equal(V.choose_action("me"), nil, "encore trop loin de l'entree, et pas de retour au coffre")
    w.station = 4
    local told
    vise.events.on("vcpdfr.evidence", function(p) told = p end)
    w.act("deliver")
    T.equal({ w.next, #V.evidence.hand, w.court[1].case == case, w.court[1].pieces, case.charges[1].proven, told.count, w.shown.name }, { 1, 0, true, 2, true, 2, "Ana Ray" } :: any)
    T.equal(V.evidence_due(), false)
end)

T.test("preuves: deposees avant la personne, elles comptent quand meme ; sans preuve, le tribunal decide tout de suite", function()
    local w, V = world()
    local r = { name = "Bo" }
    w.custody = true -- Bo est encore dans la voiture
    V.seize({ { id = "meth", name = "x" } }, r)
    w.station = 4
    w.act("deliver")
    T.equal(#w.court, 0)
    T.equal(V.evidence_holds(case_of(r, true)), true)
    T.equal({ #w.court, w.court[1].pieces }, { 1, 1 })
    T.equal(V.evidence_holds({ name = "Cy", charges = {} }), false)
end)

T.test("preuves: les traces d'une fusillade comptent contre ceux qui ont tire, ou contre X", function()
    for _, booked in { true, false } do
        local w, V = world()
        V.crime_scene = {}
        local id = V.open_scene(3)
        V.seize({ { id = "pistol", name = "x" } }, nil, id)
        V.seize({ { id = "photo", name = "x" } }, nil, id)
        if booked then
            local case = { name = "Bo", scene = V.claim_scene(), charges = { { text = "Assault on a police officer", proven = true } } }
            T.equal(V.evidence_holds(case), true, "les traces ne sont pas encore la")
        end
        w.run(1.1)
        T.equal(#w.court, 0)
        V.crime_scene = nil -- la troisieme est laissee a la police scientifique
        w.run(1.1)
        T.equal({ #w.court, V.evidence_due() }, { 0, true })
        w.station = 4
        w.act("deliver")
        w.run(1.1)
        T.equal(#w.court, 1)
        T.equal({ w.court[1].case.name, w.court[1].scene.secured, w.court[1].scene.total }, { if booked then "Bo" else "X", 2, 3 } :: any)
    end
end)

T.test("preuves: brulees avant la personne, elles ne prouvent plus rien", function()
    local w, V, C = world()
    local r = { name = "Ana Ray" }
    w.custody = true
    V.seize({ { id = "meth", name = "x" } }, r)
    w.act("store")
    w.run(C.EVIDENCE_WORK_S + 0.1)
    w.dead.car = true
    w.run(1.1)
    local case = case_of(r, true)
    T.equal(V.evidence_holds(case), true)
    T.equal({ #w.court, w.court[1].pieces, case.charges[1].proven }, { 1, 0, false } :: any)
end)

T.test("preuves: deux tireurs arretes, la meme scene compte pour les deux", function()
    local w, V = world()
    w.custody = true
    V.crime_scene = {}
    local id = V.open_scene(1)
    V.seize({ { id = "photo", name = "x" } }, nil, id)
    V.crime_scene = nil
    local a, b = { name = "A", scene = V.claim_scene(), charges = {} }, { name = "B", scene = V.claim_scene(), charges = {} }
    w.station = 4
    w.act("deliver")
    V.evidence_holds(a)
    w.custody = false -- B est encore dans le fourgon
    w.run(1.1)
    V.evidence_holds(b)
    w.run(1.1)
    T.equal(#w.court, 2)
    T.equal({ w.court[1].scene.secured, w.court[2].case.name, w.court[2].scene.secured }, { 1, "B", 1 } :: any)
end)

T.test("preuves: abandonner le dossier libere l'intervention suivante, sans rien rapporter", function()
    local w, V, C = world()
    local r = { name = "Ana Ray" }
    V.seize({ { id = "meth", name = "x" } }, r)
    w.act("store")
    w.run(C.EVIDENCE_WORK_S + 0.1)
    local case = case_of(r, true)
    V.evidence_holds(case)
    V.drop_evidence()
    T.equal({ V.evidence_due(), w.next, w.court[1].pieces, case.charges[1].proven }, { false, 1, 0, false } :: any)
end)

T.test("preuves: tout survit a un redemarrage, au nom de la personne, dans la voiture de patrouille suivante", function()
    local w, V, C = world()
    local r = { name = "Ana Ray" }
    V.seize({ { id = "meth", name = "Methamphetamine" } }, r)
    w.act("store")
    w.run(C.EVIDENCE_WORK_S + 0.1)
    V.seize({ { id = "knife", name = "Couteau" } }, { name = "Bo Li" })
    V.evidence_holds(case_of(r, true))
    w, V, C = world(true)
    T.equal({ ids(V.evidence.trunk), V.evidence.trunk[1].who, ids(V.evidence.hand), V.evidence.hand[1].who }, { "meth", "Ana Ray", "knife", "Bo Li" })
    w.run(1.1)
    T.equal(V.evidence.car, "car")
    w.at.car = nil -- le jeu a enleve la voiture
    V.my_car = nil
    w.run(1.1)
    T.equal({ V.evidence.car, #V.evidence.trunk }, { nil, 1 } :: any)
    w.at.car, V.my_car = { 0, 0, 0 }, "car"
    w.run(1.1)
    w.station = 4
    w.act("deliver")
    T.equal(#w.court, 0, "celles d'Ana sont encore au coffre")
    w.act("take")
    w.run(C.EVIDENCE_WORK_S + 0.1)
    w.act("deliver")
    T.equal({ #w.court, w.court[1].case.name }, { 1, "Ana Ray" } :: any)
    local nothing = select(2, world(true))
    T.equal(#nothing.evidence.hand + #nothing.evidence.trunk, 0)
end)

T.test("preuves: la voiture brule, l'accusation tombe", function()
    local w, V, C = world()
    local r = { name = "Ana Ray" }
    V.seize({ { id = "meth", name = "Methamphetamine" } }, r)
    w.act("store")
    w.run(C.EVIDENCE_WORK_S + 0.1)
    local case = case_of(r, true)
    V.evidence_holds(case)
    w.dead.car = true
    w.run(1.1)
    T.equal({ #V.evidence.trunk, w.rep, w.court[1].case == case, case.charges[1].proven, case.charges[1].how, case.charges[2].proven }, { 0, C.EVIDENCE_LOST_REP, true, false, "evidence", true } :: any)
end)

T.test("preuves: seulement derriere la voiture, a pied ; interrompu, rien ne bouge", function()
    local w, V = world()
    V.seize({ { id = "meth", name = "x" } }, nil)
    for _, at in { { 0, 2.4, 0 }, { 2.5, 0, 0 }, { 0, -6, 0 }, { 0, -2.4, 4 } } do
        w.at.me = at
        T.equal(V.choose_action("me"), nil)
    end
    w.at.me = { 0, -2.4, 0 }
    w.inside = "car"
    T.equal(V.choose_action("me"), nil)
    w.inside = nil
    w.act("store")
    w.run(0.5)
    w.inside = "car"
    w.run(0.2)
    T.equal({ V.evidence_work, #V.evidence.hand, #V.evidence.trunk }, { nil, 1, 0 } :: any)
end)
