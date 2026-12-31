-- @sans-script-principal
-- La fouille : objets montres et leur couleur, Y pour les corps seulement, looting du jeu coupe, le reste comme avant.
local T = require("vise_test")

local function world()
    local w: any = { at = { me = { 0, 0 }, ped = { 0, 1.5 }, car = { 1, 1 } }, dead = {}, cars = {}, calls = {}, hints = {}, results = {}, peds = {}, seed = 3 }
    local C: any = { ANIMAL_MODELS = { ["AB"] = true }, CONTROLS = {} }
    local V: any = { pad = true, nearby_peds = function() return table.clone(w.peds) end, ai = function(_, n) table.insert(w.calls, { n }) return true end }
    w.C, w.V = C, V
    V.result = function(_, text) table.insert(w.results, text) end
    V.record_for = function(_, kind) w.kind = kind; return { name = "Ana Ray", carry = w.carry } end
    local M: any = { C = C, V = V, log = function() end, hint = function(_, text) table.insert(w.hints, text) end,
        call = function(n, _, ...)
            table.insert(w.calls, { n, ... })
            if n == "ENTITY::GET_ENTITY_FORWARD_VECTOR" then return true, 0, 1, 0 end
            if string.find(n, "::IS_PED_", 1, true) or n == "PED::WAS_PED_KNOCKED_OUT" then return true, false end
            if n == "ENTITY::GET_ENTITY_MODEL" then return true, if (...) == "bird" then "0xAB" else "0xCD" end
            return true
        end,
        valid = function(h) return w.at[h] ~= nil end, pos = function(h) local p = w.at[h]; return p[1], p[2], 0 end,
        dist_between = function(a, b) local p, q = w.at[a], w.at[b]; return math.sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2) end,
        vehicle_of = function(h) return w.cars[h] end, is_dead = function(h) return w.dead[h] == true end, is_cop_quiet = function(h) return h == "cop" end,
        player_ped = function() return "me" end, stop = function() return w.stop end, show_hud = function() return true end,
        taken = function() return false end,
        rand = function() w.seed = (w.seed * 16807) % 2147483647; return (w.seed - 1) / 2147483646 end }
    M.custody = function() end
    V.seize = function(list, r) w.bag = w.bag or {}; for _, e in list do table.insert(w.bag, e.id) end; r.evidence = 1 end
    V.choose_action = function() return if V.search_near ~= nil or V.arrest_near ~= nil then { what = "body" } else nil end
    V.update_crime_scene, V.update_evidence, V.leave_crime_scene, V.hide_evidence = function() end, function() end, function() end, function() end
    require("vcpdfr/controles/downed")(M)
    require("vcpdfr/controles/search")(M)
    function w.run(s) for _ = 1, math.ceil(s / 0.05 - 0.001) do V.update_search("me", 0.05) end end
    function w.count(name, what) local n = 0; for _, c in w.calls do if c[1] == name and (what == nil or c[4] == what) then n += 1 end end; return n end
    return w, V, C
end
local BLOCK = "PAD::DISABLE_CONTROL_ACTION"

T.test("fouille: Y fouille un corps, une fois, avec ses objets et leur statut", function()
    local w, V, C = world()
    w.peds, w.dead.ped, w.carry = { "bird", "cop", "ped" }, true, { text = "un sac de cocaine", arrest = true }
    w.at.bird, w.at.cop, w.dead.bird, w.dead.cop = { 0, 0.5 }, { 0, 0.6 }, true, true
    w.run(0.3)
    T.equal(V.search_near, "ped", "ni un animal ni un collegue")
    T.truthy(V.search_begin("me"))
    local f, found = V.finds, {}
    for i, e in f.items do
        T.truthy(type(e.name) == "string" and e.at < f.work)
        if e.illegal then table.insert(found, e.id); T.truthy(i > 1) end
    end
    T.equal(found, { "cocaine" })
    T.truthy(#f.items >= 3 and #f.items <= 5)
    local told
    vise.events.on("vcpdfr.search", function(p) told = p end)
    w.run(f.work - 0.2)
    T.equal(f.done, false)
    w.run(0.4)
    T.equal({ f.done, V.finds_verdict(f) }, { true, "Objet illegal trouve", true })
    T.equal({ told.name, told.result, string.find(told.items, "cocaine", 1, true) ~= nil }, { "Ana Ray", "illegal", true })
    T.equal(w.bag, { "cocaine" }, "mis sous scelles")
    w.run(C.FINDS_KEEP_S + 0.5)
    T.equal({ V.finds == nil, V.search_near == nil, V.arrest_near }, { true, true, "ped" }, "une seule fouille, ensuite l'arrestation")
end)

T.test("fouille: la palpation fait ce qu'elle a toujours fait, seules les images sont nouvelles", function()
    local w, V, C = world()
    local r = { name = "Bo Li", carry = { text = "un couteau pliant", arrest = false } }
    w.stop, w.peds = { stage = "stopped", driver = "ped", vehicle = "car", record = r }, { "ped" }
    V.frisk(r)
    T.equal(r.frisked, true, "aussitot")
    for _, e in V.finds.items do T.equal(e.illegal, false, "un conducteur : ni arrestation ni contravention pour un couteau") end
    T.equal(w.count("TASK::CLEAR_PED_TASKS") + w.count("TASK::TASK_START_SCENARIO_IN_PLACE_HASH"), 0, "l'agent ne fait rien de plus")
    T.equal(#w.results, 0)
    w.at.me = { 0, -50 } -- s'eloigner n'interrompt rien
    w.run(V.finds.work + 0.1)
    T.equal(w.results, { "Vous avez trouve un couteau pliant." })
    local first = {}
    for _, e in V.finds.items do first[e.id] = true end
    V.frisk(r)
    for _, e in V.finds.items do T.truthy(first[e.id], "les memes objets la deuxieme fois") end
    T.equal(w.bag, nil, "rien d'illegal, rien au sac")
    V.frisk({ name = "Cy" })
    T.equal(#w.results, 2, "une image remplacee donne quand meme son message")
    w.run(V.finds.work + 0.1)
    T.equal(w.results[3], "Rien sur eux.")
    w.stop = nil -- le controle est fini : l'image part vite
    w.run(2.2)
    T.equal(V.finds, nil)
    -- a pied, le catalogue connait une contravention : rouge
    w.stop = { stage = "stopped", foot = true, driver = "ped", vehicle = "ped" }
    V.frisk({ name = "Cy", carry = { text = "un slim jim et un tournevis", arrest = false } })
    T.equal({ V.finds_verdict(V.finds) }, { "Infraction constatee : contravention possible", true })
    -- pendant la fouille de la voiture, les images de la voiture restent
    local car = V.finds
    V.searching = {}
    V.frisk({ name = "Cy" })
    T.equal({ V.finds == car, w.results[#w.results] }, { true, "Rien sur eux." })
    T.truthy(C.FINDS_KEEP_S > 2)
end)

T.test("fouille: les objets de la voiture, l'illegal seulement a sa place", function()
    local _, V = world()
    local r = { spot = "trunk", contraband = { text = "une canette de biere ouverte", arrest = false } }
    for _, area in { "driver", "passenger", "rear", "trunk" } do
        local illegal = 0
        for _, e in V.car_finds(r, area) do if e.illegal then illegal += 1; T.equal({ e.id, e.fine }, { "beer", true }) end end
        T.equal(illegal, if area == "trunk" then 1 else 0)
    end
end)

T.test("fouille: les objets apparaissent l'un apres l'autre dans leur case, a cote de la radio aussi", function()
    local w, V, C = world()
    for _, name in { "G_C", "G_T", "G_M", "G_W", "G_H" } do C[name] = { 1, 1, 1, 1 } end
    for _, width in { 1440, 1920, 2560 } do
        for _, beside in { false, true } do
            local shown = {}
            V.UI = { draw = { width = function() return width end, height = function() return 1080 end, set_alpha = function() end, rect = function() end,
                round_rect = function(x, _, rw) T.truthy(x >= 20 and x + rw <= width - (if beside then 430 else 0), width) end } }
            V.put, V.cap = function() end, function(n) return n end
            V.wrap_lines = function(_, text) return { text } end
            V.picture = function(path, x, y, s) shown[path] = { x + s / 2, y + s / 2, s } end
            V.record = function(fn, ...) fn(...) end
            V.record_beside = function(fn, ...) fn(...) return true end
            V.show_finds({ title = "X", name = "Y", items = V.car_finds({ spot = "rear", contraband = { text = "un sachet de cocaine", arrest = true }, car_things = { rear = { "gator" } } }, "rear"), work = 3 })
            w.run(0.5)
            V.draw_finds(beside)
            local early = shown["vcpdfr/items/gator.png"]
            T.truthy(early ~= nil and shown["vcpdfr/items/cocaine.png"] == nil, "le premier seulement")
            w.run(2.7)
            V.draw_finds(beside)
            local a, b = shown["vcpdfr/items/gator.png"], shown["vcpdfr/items/cocaine.png"]
            T.truthy(b[1] > a[1] and math.abs(a[2] - b[2]) < 1 and a[2] > 800)
            T.near(a[1], early[1], 0.01)
            T.near(a[2], early[2], 0.01)
        end
    end
end)

T.test("fouille: un passant vivant n'est jamais une cible", function()
    local w, V = world()
    w.peds = { "ped" }
    w.run(0.6)
    T.equal(V.search_near, nil)
    w.dead.ped = true
    w.run(0.3)
    T.equal(V.search_near, "ped")
end)

T.test("fouille: celle d'un corps s'arrete si l'agent s'eloigne, et ne compte pas", function()
    for _, change in { function(w) w.at.me = { 0, -9 } end, function(w) w.cars.me = "car" end, function(w) w.dead.me = true end } do
        local w, V = world()
        w.peds, w.dead.ped = { "ped" }, true
        w.run(0.3)
        V.search_begin("me")
        w.run(0.5)
        change(w)
        w.run(0.1)
        T.equal(V.finds, nil)
        T.equal(w.hints[#w.hints], "Fouille interrompue.")
        T.equal(w.count("TASK::CLEAR_PED_TASKS"), 1)
    end
end)

T.test("fouille: le looting du jeu est coupe a pied, les autres actions de Y seulement devant une cible", function()
    local w, V, C = world()
    w.run(0.05)
    T.equal(w.count(BLOCK), #C.LOOT_CONTROLS)
    w.calls, w.peds, w.dead.ped = {}, { "ped" }, true
    w.run(0.3)
    T.truthy(w.count(BLOCK) > 6 * #C.LOOT_CONTROLS)
    w.cars.me, w.calls = "car", {}
    w.run(0.3)
    T.equal(w.count(BLOCK), 0, "en voiture, rien n'est coupe")
end)

T.test("fouille: chaque objet connu a un nom, et les textes du mod trouvent leur image", function()
    local Items = require("vcpdfr/controles/items")
    for _, pool in { Items.POCKETS, Items.CAR } do
        for _, id in pool do T.truthy(Items.NAMES[id] ~= nil, id) end
    end
    for text, id in { ["un sachet de pilules sans ordonnance"] = "pills", ["une arme de poing chargee"] = "pistol", ["un fusil a canon scie"] = "shotgun",
        ["une pile de fausses pieces d'identite"] = "fake_ids", ["un rouleau de billets et une balance"] = "deal", ["un sac de cocaine"] = "cocaine",
        ["une liasse de cartes bancaires volees"] = "bank_cards", ["une pile de plaques d'immatriculation volees"] = "plates", ["un sac signale vole"] = "stolen_bag",
        ["une glaciere pleine de bieres ouvertes"] = "cooler", ["une canette de biere ouverte"] = "beer", ["quelques grammes de meth"] = "meth",
        ["une boite d'appareils electroniques voles"] = "electronics", ["marchandises impayees du magasin"] = "shop_goods", ["a crate of new phones"] = "electronics",
        ["something strange"] = "evidence" } do
        T.equal(Items.id_of(text), id, text)
        T.truthy(Items.NAMES[id] ~= nil)
    end
end)
