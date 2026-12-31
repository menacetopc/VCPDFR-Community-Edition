-- @sans-script-principal
-- Les personnages : chacun sa carriere, rien ne se perd au changement ni si le jeu s'arrete au milieu.
local T = require("vise_test")
local store = require("vcpdfr/technique/store")
local KEYS = { "officers", "officer_o1", "officer_o2", "officer_o3", "xp", "arrests", "citations", "pursuits_won", "duty_pay", "reputation", "misconduct", "armory", "uniform_pick", "swat_uniform_pick", "uniform_pieces", "mil_xp", "mil_stats", "shift" }

local function world(keep: boolean?)
    if not keep then for _, k in KEYS do store.remove(k) end end
    local w: any = { hints = {}, duty = false, prisoners = {}, n = 1000, put = {}, dropped = {}, orders = {}, answers = {} }
    local C: any = { REP_START = 50, PAY_START = 750, FIRST_NAMES = { "Ana" }, LAST_NAMES = { "Ray" }, UNIFORMS = { { name = "KC" }, { name = "VC" }, { name = "SWAT", swat_only = true } } }
    local V: any = { new_shift = function() return { secs = 0, xp = 0 } end, forget_orders = function() w.forgot = true end, mil_career = function() w.mil = store.get("mil_xp") end, note = function() end,
        mdt_put = function(into, id, v) if into == "officers" then w.put[id] = v end end, mdt_drop = function(_, id) table.insert(w.dropped, id) end, mdt_order = function(id, fn) w.orders[id] = fn end,
        mdt_answer = function(_, ok, text) table.insert(w.answers, { ok, text }) end, take_picture = function() return "p1" end }
    w.C, w.V = C, V
    local function num(k, d) return tonumber(store.get(k)) or d end
    w.career = { xp = num("xp", 0), arrests = num("arrests", 0), citations = num("citations", 0), pursuits_won = num("pursuits_won", 0) }
    V.pay, V.rep, V.uniform_pick, V.shift = num("duty_pay", 750), num("reputation", 50), num("uniform_pick", 1), V.new_shift()
    require("vcpdfr/carriere/characters")({ C = C, V = V, log = function() end, hint = function(_, t) table.insert(w.hints, t) end, pick = function(l) return l[1] end,
        rand_int = function() w.n += 1 return w.n end, xp = function() return w.career.xp end, rank = function() return "R" .. w.career.xp end, rank_of = function(n) return "R" .. n end,
        on_duty = function() return w.duty end, prisoners = function() return w.prisoners end, set_career = function(c) w.career = c end })
    return w, V, C
end

T.test("personnages: la carriere d'avant devient celle du premier", function()
    world() -- vide les valeurs
    for _, k in KEYS do store.remove(k) end
    store.set("xp", 900)
    store.set("arrests", 12)
    store.set("duty_pay", 4000)
    local w, V = world(true)
    T.equal({ V.officer.name, V.officer.id, w.career.xp, V.officer.tally.arrests, V.pay }, { "Ana Ray", "o1", 900, 12, 4000 } :: any)
    V.show_officers()
    T.equal({ w.put.o1.xp, w.put.o1.active, w.put.o1.figures.arrests, w.put.o1.rank }, { 900, true, 12, "R900" } :: any)
end)

T.test("personnages: chacun ses valeurs, aller et retour", function()
    local w, V = world()
    w.career.xp = 900
    store.set("xp", 900); store.set("duty_pay", 4000); store.set("reputation", 80); store.set("uniform_pick", 2); store.set("armory", { owned = { rifle = true } }); store.set("mil_xp", 77)
    V.pay, V.rep, V.uniform_pick = 4000, 80, 2
    T.truthy(V.create_officer({ name = "Hank  Morrow", badge = "77", callsign = "1-A-12" }))
    T.equal({ V.officer.id, w.career.xp }, { "o1", 900 } :: any, "creer ne change rien")
    T.equal({ V.change_officer("o2") }, { true, "Hank Morrow" } :: any)
    T.equal({ w.career.xp, V.pay, V.rep, V.uniform_pick, next(V.armory.owned), store.get("xp"), w.mil, w.forgot }, { 0, 750, 50, 1, nil, nil, nil, true } :: any)
    w.career.xp = 40
    store.set("xp", 40)
    T.truthy(V.change_officer("o1"))
    T.equal({ w.career.xp, V.pay, V.rep, V.uniform_pick, V.armory.owned.rifle, w.mil }, { 900, 4000, 80, 2, true, 77 } :: any)
    T.equal(store.get("officer_o1"), nil, "rien en double")
    T.equal({ w.put.o2.xp, w.put.o2.active, w.put.o1.active }, { 40, false, true } :: any)
    -- au prochain lancement
    w, V = world(true)
    T.equal({ V.officer.id, w.career.xp }, { "o1", 900 } :: any)
    T.truthy(V.change_officer("o2"))
    T.equal(w.career.xp, 40)
end)

T.test("personnages: le jeu s'arrete au milieu, rien n'est perdu", function()
    local w, V = world()
    store.set("xp", 900)
    w.career.xp = 900
    V.create_officer({ name = "Bo Li" })
    V.change_officer("o2")
    -- comme si l'arret etait venu juste apres la marque : o1 choisi, ses valeurs pas encore revenues
    local all = store.get("officers")
    all.active, all.loading = "o1", true
    store.set("officers", all)
    store.set("xp", 5)
    w, V = world(true)
    T.equal({ V.officer.id, w.career.xp, store.get("xp"), store.get("officers").loading }, { "o1", 900, 900, nil } :: any)
end)

T.test("personnages: seulement hors service et sans affaire en cours", function()
    local w, V = world()
    V.create_officer({ name = "Bo Li" })
    w.duty = true
    T.equal({ V.change_officer("o2") }, { false, "Quittez d'abord le service." } :: any)
    w.duty = false
    w.prisoners = { {} }
    T.equal((V.change_officer("o2")), false)
    w.prisoners = {}
    V.evidence_due = function() return true end
    T.equal({ V.change_officer("o2") }, { false, "Deposez d'abord les preuves au commissariat." } :: any)
    V.evidence_due = function() return false end
    T.truthy(V.change_officer("o2"))
end)

T.test("personnages: noms propres, limites, suppression", function()
    local w, V, C = world()
    T.equal({ V.edit_officer("o1", { name = "A" }) }, { false, "Le nom est trop court." } :: any)
    V.edit_officer("o1", { name = "  J.\n~r~<b>Mendez  ", badge = "123456789012345", note = string.rep("é", 300) })
    T.equal({ V.officer.name, V.officer.badge, #V.officer.note }, { "J. rbMendez", "123456789012", 400 } :: any)
    T.equal((V.edit_officer("x", { name = "Bo" })), false)
    T.equal({ V.remove_officer("o1") }, { false, "Choisissez d'abord un autre personnage." } :: any)
    for _ = 2, C.OFFICERS_MAX do T.truthy(V.create_officer()) end
    T.equal((V.create_officer()), false)
    T.truthy(V.remove_officer("o3"))
    T.equal(w.dropped, { "o3" })
    T.truthy(V.create_officer())
    T.equal(V.change_officer("o3"), false, "un numero ne sert qu'une fois")
    T.truthy(V.change_officer("o9"))
end)

T.test("personnages: les chiffres d'une vie", function()
    local _, V = world()
    V.note("duty", true)
    V.note("ticket", true, true)
    V.note("ticket", false)
    V.note("booked", {})
    V.note("release", "warn")
    V.note("force", "bad")
    V.note("xp", 50, 75)
    V.note("xp", -50, -50)
    V.tell("verdict", { name = "Bo" }, "part")
    V.tell("verdict", { name = "X" }, "charged")
    V.tell("evidence", { {}, {} }, "station")
    vise.events.emit("vcpdfr.call", { activity = "responding", before = "offer", call = "theft" })
    vise.events.emit("vcpdfr.call", { activity = "stop", before = "responding", call = "theft" })
    V.shift = { secs = 3700, xp = 120 }
    V.note("duty", false)
    T.equal(V.officer.tally, { arrests = 1, citations = 1, pursuits = 0, shifts = 1, warnings = 1, force = 1, earned = 75, won = 1, evidence = 2, calls = 1, secs = 3700, best_shift = 120 })
    local rows = {}
    for _, r in V.officer_rows("officer_stats", {}, function(label, _, _, _, value, badge) return { label, value, badge } end) do rows[r[2]] = r[3] end
    T.equal({ rows.secs, rows.earned, rows.best_shift, rows.arrests }, { "1 H 01", "$75", "120 XP", "1" })
end)

T.test("personnages: les ordres de l'ordinateur de police", function()
    local w, V = world()
    w.orders.officer_new({ n = 1, value = { name = "Bo Li" } })
    w.orders.officer_pick({ n = 2, value = "o2" })
    w.orders.officer_photo({ n = 3 })
    w.orders.officer_edit({ n = 4, value = "x" })
    w.orders.officer_edit({ n = 5, value = { id = "o2", callsign = "9" } })
    w.orders.officer_remove({ n = 6, value = "o1" })
    T.equal({ V.officer.name, V.officer.photo, V.officer.callsign, #w.answers, w.answers[5][1] }, { "Bo Li", "p1", "9", 5, true } :: any)
end)
