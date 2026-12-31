-- @sans-script-principal
-- Le parquet : assez de preuves pour la gravite des faits, sinon ni poursuites ni prime.
local T = require("vise_test")

local function world()
    local w: any = { xp = 0, hints = {}, notes = {} }
    local C: any = {}
    local V: any = { note = function(_, a, b) table.insert(w.notes, { a, b }) end }
    require("vcpdfr/carriere/prosecutor")({ C = C, V = V, log = function() end, hint = function(_, t) table.insert(w.hints, t) end, add_xp = function(n) w.xp += n end })
    return w, V, C
end
local function case(...) return { name = "Ana Ray", charges = { ... } } end
local function thing(text, proven) return { text = "Possession: " .. text, proven = proven ~= false, how = "frisk", bag = true } end
local ASSAULT = { text = "Assault on a police officer", proven = true }
local TEST = { text = "Driving under the influence", proven = true, how = "breath test" }

T.test("parquet: la gravite vient de l'objet ou des faits", function()
    local _, V = world()
    for _, k in { { case(thing("une arme de poing chargee sans permis")), 3 }, { case(thing("un sac de cocaine")), 2 }, { case(thing("un sachet d'herbe")), 1 },
        { case(ASSAULT), 3 }, { case(TEST), 2 }, { case(), 1 }, { { name = "X", scene = "s1", charges = {} }, 3 } } do
        T.equal(V.case_severity(k[1]), k[2])
    end
end)

T.test("parquet: tout est la, prime entiere selon la gravite", function()
    local w, V, C = world()
    V.prosecute(case(thing("un sachet d'herbe")), 1, nil)
    T.equal(w.xp, C.CASE_BONUS[1])
    V.prosecute(case(thing("un sac de cocaine"), TEST), 1, nil)
    T.equal(w.xp, C.CASE_BONUS[1] + C.CASE_BONUS[2])
    V.prosecute(case(ASSAULT, thing("une arme de poing")), 1, { secured = 5, total = 5 })
    T.equal(w.xp, C.CASE_BONUS[1] + C.CASE_BONUS[2] + C.CASE_BONUS[3])
    T.equal(w.notes, { { true, true }, { true, true }, { true, true } })
end)

T.test("parquet: faits graves, trop peu de preuves : rien du tout", function()
    local w, V = world()
    V.prosecute(case(ASSAULT), 0, { secured = 1, total = 6 }) -- une trace, et ce que l'agent a vu
    V.prosecute(case(thing("une arme de poing"), { text = "Vehicle theft", proven = false, how = "plate check" }), 1, nil)
    V.prosecute(case(thing("un sac de cocaine", false)), 0, nil) -- perdues en route
    T.equal(w.xp, 0)
    T.equal(w.notes, { { false }, { false }, { false } })
    T.equal(w.hints[1], "Pas de poursuites contre Ana Ray : 2 preuves sur 3 necessaires. Aucune prime.")
end)

T.test("parquet: le salaire de l'arrestation attend aussi la decision", function()
    local w, V, C = world()
    local c = case(thing("une arme de poing"))
    c.pay = 160
    V.prosecute(c, 0, nil)
    T.equal(w.xp, 0)
    V.prosecute(c, 1, nil)
    T.equal(w.xp, 160 + C.CASE_BONUS[3])
end)

T.test("parquet: jamais plus de preuves que l'affaire n'en offre", function()
    local w, V, C = world()
    V.prosecute(case(thing("une arme de poing")), 1, nil) -- l'arme est tout ce qu'il y avait
    T.equal(w.xp, C.CASE_BONUS[3])
    V.prosecute(case(ASSAULT, thing("une arme de poing")), 1, nil)
    T.equal(w.xp, C.CASE_BONUS[3] * 2)
end)

T.test("parquet: assez, mais pas tout : demi-prime", function()
    local w, V, C = world()
    V.prosecute(case(ASSAULT), 0, { secured = 3, total = 6 })
    T.equal(w.xp, C.CASE_BONUS[3] / 2)
    V.prosecute(case(TEST, thing("un sac de cocaine"), { text = "Vehicle theft", proven = false, how = "plate check" }), 1, nil)
    T.equal(w.xp, C.CASE_BONUS[3] / 2 + C.CASE_BONUS[2] / 2)
    -- ce que l'agent a vu ne compte qu'une fois
    V.prosecute(case(ASSAULT, { text = "Fleeing a police officer", proven = true }), 0, { secured = 1, total = 5 })
    T.equal(w.notes[3], { false })
end)
