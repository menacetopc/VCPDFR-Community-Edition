-- @sans-script-principal
-- La fouille : cible, objets trouves et leur statut, preuve seulement a la fin, looting du jeu coupe.
local T = require("vise_test")

local function world()
    local w: any = { at = { me = { 0, 0 }, ped = { 0, 1.5 }, car = { 1, 1 } }, dead = {}, cars = {}, calls = {}, hints = {}, peds = {}, seed = 3 }
    local C: any = { ANIMAL_MODELS = { ["AB"] = true }, CONTROLS = {} }
    local V: any = { pad = true, nearby_peds = function() return table.clone(w.peds) end, ai = function(_, n) table.insert(w.calls, { n }) return true end }
    w.C, w.V = C, V
    V.record_for = function(_, kind) w.kind = kind; return { name = "Ana Ray", carry = w.carry } end
    local M: any = { C = C, V = V, log = function() end, hint = function(_, text) table.insert(w.hints, text) end,
        call = function(n, _, ...)
            table.insert(w.calls, { n, ... })
            if n == "ENTITY::GET_ENTITY_FORWARD_VECTOR" then return true, 0, 1, 0 end
            if n == "ENTITY::GET_ENTITY_MODEL" then return true, if (...) == "bird" then "0xAB" else "0xCD" end
            return true
        end,
        valid = function(h) return w.at[h] ~= nil end, pos = function(h) local p = w.at[h]; return p[1], p[2], 0 end,
        dist_between = function(a, b) local p, q = w.at[a], w.at[b]; return math.sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2) end,
        vehicle_of = function(h) return w.cars[h] end, is_dead = function(h) return w.dead[h] == true end, is_cop_quiet = function(h) return h == "cop" end,
        player_ped = function() return "me" end, stop = function() return w.stop end, show_hud = function() return true end,
        taken = function() return false end,
        rand = function() w.seed = (w.seed * 16807) % 2147483647; return (w.seed - 1) / 2147483646 end }
    require("vcpdfr/controles/search")(M)
    function w.run(s) for _ = 1, math.ceil(s / 0.05 - 0.001) do V.update_search("me", 0.05) end end
    function w.count(name, what) local n = 0; for _, c in w.calls do if c[1] == name and (what == nil or c[4] == what) then n += 1 end end; return n end
    return w, V, C
end
local BLOCK = "PAD::DISABLE_CONTROL_ACTION"

T.test("fouille: Y fouille un corps, une fois, avec ses objets et leur statut", function()
    local w, V = world()
    w.peds, w.dead.ped, w.carry = { "bird", "cop", "ped" }, true, { text = "un sac de cocaine", arrest = true }
    w.at.bird, w.at.cop, w.dead.bird, w.dead.cop = { 0, 0.5 }, { 0, 0.6 }, true, true
    w.run(0.3)
    T.equal(V.search_near, "ped", "ni un animal ni un collegue")
    T.truthy(V.search_begin("me"))
    local f = V.finds
    local found = {}
    for i, e in f.items do
        T.truthy(type(e.name) == "string" and e.at < f.work)
        if e.status == "illegal" then table.insert(found, e.id); T.truthy(i > 1) else T.equal(e.status, "legal") end
    end
    T.equal(found, { "cocaine" })
    T.truthy(#f.items >= 3 and #f.items <= 5)
    T.equal(V.radio_away, true)
    local told
    vise.events.on("vcpdfr.search", function(p) told = p end)
    w.run(f.work - 0.2)
    T.equal(f.done, false)
    w.run(0.4)
    T.equal({ f.done, (select(2, V.finds_verdict(f))) }, { true, "illegal" })
    T.equal({ told.name, told.result, string.find(told.items, "cocaine", 1, true) ~= nil }, { "Ana Ray", "illegal", true })
    w.run(w.C.FINDS_KEEP_S + 0.5)
    T.equal({ V.finds, V.search_near }, {}, "un corps ne se fouille qu'une fois")
end)

T.test("fouille: une personne controlee se fouille par la radio, jamais avec Y", function()
    local w, V = world()
    local r = { name = "Bo Li", carry = { text = "un couteau pliant", arrest = false } }
    w.stop, w.peds = { stage = "stopped", driver = "ped", vehicle = "car", record = r }, { "ped" }
    w.cars.ped = "car"
    V.frisk(r)
    T.equal({ V.finds, w.hints[1] }, { nil, "Faites sortir le conducteur d'abord." })
    w.cars.ped = nil
    w.run(0.3)
    T.equal(V.search_near, nil, "vivant : Y ne le fouille pas")
    V.frisk(r)
    for _, e in V.finds.items do T.equal(e.status, "legal", "un conducteur : ni arrestation ni contravention pour un couteau") end
    T.equal(r.frisked, nil, "pas de preuve avant la fin")
    w.run(V.finds.work + 0.1)
    T.equal(r.frisked, true)
    local first = {}
    for _, e in V.finds.items do first[e.id] = true end
    V.frisk(r)
    for _, e in V.finds.items do T.truthy(first[e.id], "les memes objets la deuxieme fois") end
    -- le controle est fini : l'image part vite
    w.run(V.finds.work + 0.1)
    w.stop = nil
    w.run(2.3)
    T.equal(V.finds, nil)
    -- a pied, le catalogue connait une contravention
    w.stop = { stage = "stopped", foot = true, driver = "ped", vehicle = "ped", record = { name = "Cy", carry = { text = "un slim jim et un tournevis", arrest = false } } }
    V.frisk(w.stop.record)
    T.equal((select(2, V.finds_verdict(V.finds))), "fine")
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

T.test("fouille: interrompue si l'agent s'eloigne ou si la personne attaque", function()
    for _, change in { function(w) w.at.me = { 0, -9 } end, function(w) w.stop.armed = {} end, function(w) w.stop = nil end, function(w) w.cars.me = "car" end } do
        local w, V = world()
        w.stop = { stage = "stopped", driver = "ped", vehicle = "car", record = { name = "Bo Li" } }
        V.frisk(w.stop.record)
        local r = w.stop.record
        w.run(0.5)
        change(w)
        w.run(0.1)
        T.equal({ V.finds, r.frisked }, {})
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
