-- @sans-script-principal
-- Une carriere par service : rien ne se perd au changement, a l'effacement, ni si la sauvegarde disparait.
local T = require("vise_test")
local store = require("vcpdfr/technique/store")
local VALUES = { "departments", "career_undo", "xp", "arrests", "citations", "pursuits_won", "duty_pay", "reputation", "misconduct", "armory", "uniform_pick", "swat_uniform_pick", "uniform_pieces", "mil_xp", "mil_stats", "shift" }
local IDS = { "vice_city", "vice_beach", "vice_dade", "key_lento", "highway", "leonard", "mariana", "hamlet", "port_gellhorn", "ambrosia", "capri", "watson_bay", "coast_guard" }
local base: any = nil -- le module entendant encore les evenements, un seul monde a la fois

local function wipe()
    for _, k in VALUES do store.remove(k) end
    for _, k in IDS do store.remove("career_" .. k) end
end
local function world(keep: boolean?)
    if not keep then wipe() end
    local w: any = { hints = {}, duty = false, prisoners = {}, put = {}, db = {}, orders = {}, answers = {} }
    base = w
    local C: any = { BUILTIN_STATIONS = { { builtin = "vice_city_pd", x = 0, y = 0 }, { builtin = "vice_beach_pd", x = 1000, y = 0 }, { builtin = "leonida_highway_patrol", x = 0, y = 100 } }, REP_START = 50, PAY_START = 750, UNIFORMS = { { name = "Key Lento Patrol" }, { name = "KC Patrol" }, { name = "NOOSE SWAT", swat_only = true }, { name = "Vice City Patrol" }, { name = "Vice City Bike" }, { name = "MC Patrol" }, { name = "Vice Beach Patrol" } } }
    local V: any = { new_shift = function() return { secs = 0, xp = 0 } end, forget_orders = function() w.forgot = true end, mil_career = function() w.mil = store.get("mil_xp") end, note = function() end,
        mdt_put = function(into, id, v)
            if into == "departments" then w.put[id] = v
            elseif base == w then w.db[id] = w.db[id] or {}; for k, x in v do w.db[id][k] = x end end
        end,
        mdt_order = function(id, fn) w.orders[id] = fn end, mdt_answer = function(_, ok, text) table.insert(w.answers, { ok, text }) end }
    w.C, w.V = C, V
    local function num(k, d) return tonumber(store.get(k)) or d end
    w.career = { xp = num("xp", 0) }
    V.pay, V.rep, V.uniform_pick, V.shift = num("duty_pay", 750), num("reputation", 50), num("uniform_pick", 1), V.new_shift()
    w.at = { 0, 0 }
    require("vcpdfr/carriere/departments")({ position = function() return w.at[1], w.at[2] end, C = C, V = V, log = function() end, hint = function(_, t) table.insert(w.hints, t) end, xp = function() return w.career.xp end, rank = function() return "R" .. w.career.xp end,
        rank_of = function(n) return "R" .. n end, on_duty = function() return w.duty end, prisoners = function() return w.prisoners end, set_career = function(c) w.career = c end })
    function w.run(s) for _ = 1, math.ceil(s / 0.5) do V.update_careers(0.5) end end
    function w.earn(xp, pay) w.career.xp = xp; store.set("xp", xp); V.pay = pay; store.set("duty_pay", pay) end
    return w, V, C
end

T.test("services: la carriere d'avant va au service de l'uniforme porte", function()
    wipe()
    store.set("xp", 900); store.set("arrests", 12); store.set("uniform_pick", 5)
    local w, V = world(true)
    T.equal({ V.department.id, V.career_fresh(), w.career.xp, V.career_card().figures.arrests, V.career_card().name }, { "vice_city", false, 900, 12, "Jason Duval" } :: any)
    V.start_career({ builtin = "vice_beach_pd" })
    T.equal(V.department.id, "vice_city", "seul le tout premier service suit le poste")
end)

T.test("services: le premier poste decide, chaque uniforme a son service", function()
    local w, V = world()
    T.truthy(V.career_fresh())
    V.start_career({ builtin = "vice_beach_pd" })
    T.equal({ V.department.id, V.uniform_pick, V.career_fresh(), w.hints[1] }, { "vice_beach", 7, false, "Jason Duval, R0 : Vice Beach Police Department." } :: any)
    T.equal({ V.uniform_allowed(7), V.uniform_allowed(2), V.uniform_allowed(4), V.uniform_allowed(6) }, { true, true, false, false })
    T.equal({ V.department_at({ builtin = "vice_city_pd" }).id, V.department_at({}), V.department_at(nil) }, { "vice_city", nil, nil } :: any)
end)

T.test("services: chacun sa progression, aller et retour, apres un redemarrage aussi", function()
    local w, V = world()
    V.start_career({ builtin = "vice_city_pd" })
    w.earn(900, 4000)
    store.set("armory", { owned = { rifle = true } }); store.set("mil_xp", 77); store.set("reputation", 80); store.set("uniform_pick", 5)
    V.rep = 80
    T.equal({ V.change_department("mariana") }, { true, "Mariana County Sheriff's Department" } :: any)
    T.equal({ w.career.xp, V.pay, V.rep, V.uniform_pick, next(V.armory.owned), w.mil, w.forgot }, { 0, 750, 50, 6, nil, nil, true } :: any)
    w.earn(40, 800)
    w, V = world(true)
    T.equal({ V.department.id, w.career.xp }, { "mariana", 40 } :: any)
    V.change_department("vice_city")
    T.equal({ w.career.xp, V.pay, V.rep, V.uniform_pick, V.armory.owned.rifle, w.mil, store.get("career_vice_city") }, { 900, 4000, 80, 5, true, 77, nil } :: any)
    V.show_careers()
    T.equal({ w.put.vice_city.active, w.put.mariana.xp, w.put.mariana.active, w.put.capri.money }, { true, 40, false, 750 } :: any)
    -- arret au milieu d'un changement
    V.change_department("mariana")
    local all = store.get("departments")
    all.active, all.loading = "vice_city", true
    store.set("departments", all); store.set("xp", 3)
    w, V = world(true)
    T.equal({ V.department.id, w.career.xp, store.get("xp") }, { "vice_city", 900, 900 } :: any)
end)

T.test("services: effacer un service, revenir en arriere, tout effacer", function()
    local w, V = world()
    V.start_career({ builtin = "vice_city_pd" })
    w.earn(900, 4000)
    V.change_department("capri")
    w.earn(70, 900)
    w.duty = true
    T.equal({ V.reset_career("capri") }, { false, "Quittez d'abord le service." } :: any)
    w.duty = false
    -- a la radio : deux fois
    T.equal(V.career_action("career_reset", "capri"), "Validez encore une fois pour effacer.")
    T.equal(w.career.xp, 70)
    T.equal(V.career_action("career_reset", "all"), "Validez encore une fois pour effacer.", "un autre choix redemande")
    V.career_action("career_reset", "capri")
    T.equal(V.career_action("career_reset", "capri"), "Progression effacee.")
    T.equal({ w.career.xp, V.pay, V.department.id }, { 0, 750, "capri" } :: any)
    T.equal(V.career_action("career_undo", nil), "Progression retablie.")
    T.equal({ w.career.xp, V.pay }, { 70, 900 })
    T.equal((V.undo_reset()), false)
    -- un service ou l'on n'est pas
    T.truthy(V.reset_career("vice_city"))
    T.equal(w.career.xp, 70)
    T.truthy(V.undo_reset())
    V.change_department("vice_city")
    T.equal(w.career.xp, 900)
    V.reset_career("all")
    V.change_department("capri")
    T.equal({ w.career.xp, V.career_card().figures }, { 0, {} } :: any)
    V.career_action("career_reset", "capri")
    w.run(20)
    T.equal(V.career_action("career_reset", "capri"), "Validez encore une fois pour effacer.", "trop tard")
end)

T.test("services: la base de donnees rend tout quand la sauvegarde a disparu", function()
    local w, V = world()
    V.update_careers(1)
    T.equal(next(w.db), nil, "d'abord regarder ce qu'elle contient")
    vise.events.emit("vcpdfr.core.mdt.db", { careers = 0 })
    V.start_career({ builtin = "vice_city_pd" })
    w.earn(900, 4000)
    w.run(10)
    V.change_department("capri")
    w.earn(70, 900)
    V.note("ticket", true)
    w.run(10)
    T.equal({ w.db.vice_city.xp.v, w.db.capri.xp.v, w.db._list.active.v }, { 900, 70, "capri" } :: any)
    local saved = w.db
    w, V = world() -- tout est efface
    local asked = 0
    vise.events.on("vcpdfr.core.mdt.restore", function() asked += 1 end)
    vise.events.emit("vcpdfr.core.mdt.db", { careers = 3 })
    T.equal(asked, 1)
    for id, e in saved do
        for key, value in e do vise.events.emit("vcpdfr.core.mdt.career", { id = id, key = key, value = value }) end
    end
    vise.events.emit("vcpdfr.core.mdt.career", { done = true })
    T.equal({ V.department.id, w.career.xp, V.pay, V.career_card().figures.citations }, { "capri", 70, 900, 1 } :: any)
    V.change_department("vice_city")
    T.equal({ w.career.xp, V.pay }, { 900, 4000 })
end)

T.test("services: les chiffres d'une carriere", function()
    local _, V = world()
    V.start_career({ builtin = "vice_city_pd" })
    V.note("duty", true)
    for _, n in { { "ticket", true }, { "ticket", false }, { "booked", {} }, { "release", "warn" }, { "force", "bad" }, { "xp", 50, 75 }, { "xp", -50, -50 } } do V.note(n[1], n[2], n[3]) end
    V.tell("verdict", { name = "Bo" }, "part")
    V.tell("verdict", { name = "X" }, "charged")
    V.tell("evidence", { {}, {} }, "station")
    vise.events.emit("vcpdfr.call", { activity = "responding", before = "offer", call = "theft" })
    vise.events.emit("vcpdfr.call", { activity = "stop", before = "responding", call = "theft" })
    V.shift = { secs = 3700, xp = 120 }
    V.note("duty", false)
    local rows = {}
    for _, r in V.career_rows("career_stats", {}, function(label, _, _, _, value, badge) return { label, value, badge } end) do rows[r[2]] = r[3] end
    T.equal({ rows.shifts, rows.secs, rows.calls, rows.arrests, rows.citations, rows.warnings, rows.evidence, rows.won, rows.lost, rows.force, rows.earned, rows.best_shift },
        { "1", "1 H 01", "1", "1", "1", "1", "2", "1", "0", "1", "$75", "120 XP" })
end)

T.test("services: chaque poste a sa zone, la Highway Patrol et le SWAT ont tout Leonida", function()
    local w, V, C = world()
    V.start_career({ builtin = "vice_city_pd" })
    T.equal({ V.zone_at(400, 0), V.zone_at(600, 0), V.zone_at(0, 90) }, { "vice_city", "vice_beach", "vice_city" })
    T.equal({ V.in_zone(400, 0), V.in_zone(600, 0), V.in_zone(nil, nil) }, { true, false, true })
    vise.events.emit("vcpdfr.core.mdt.db", { careers = 0 })
    w.duty, w.at = true, { 600, 0 }
    local before = #w.hints
    w.run(C.ZONE_WAIT_S - 1)
    T.equal(#w.hints, before, "un detour ne se remarque pas")
    w.run(20)
    T.equal(#w.hints, before + 1, "dit une fois")
    T.truthy(string.find(w.hints[#w.hints], "Vice Beach Police Department", 1, true) ~= nil)
    w.at = { 100, 0 }
    w.run(2)
    T.equal(#w.hints, before + 2)
    V.duty_mode = "swat"
    T.truthy(V.in_zone(600, 0))
    V.duty_mode, w.duty = "patrol", false
    V.change_department("highway")
    T.truthy(V.in_zone(600, 0))
    V.change_department("vice_city")
    C.ZONES_ON = false
    T.truthy(V.in_zone(600, 0))
end)
