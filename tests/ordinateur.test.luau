-- @sans-script-principal
-- L'ordinateur de police : ce que le jeu envoie a la page, ce que la page peut demander.
local T = require("vise_test")
local store = require("vcpdfr/technique/store")

-- une seule fois, pour le monde du moment : VISE accepte 64 abonnements par script
local now: any = nil
vise.events.on("vcpdfr.core.mdt.put", function(m) now.take(m) end)
vise.events.on("vcpdfr.core.mdt.photo", function() now.photos += 1 end)
vise.events.on("vcpdfr.core.mdt.open", function() now.opened += 1 end)
vise.events.on("vcpdfr.core.mdt.start", function(p) now.port = p.port end)
vise.events.on("vcpdfr.mdt.report", function(p) table.insert(now.reports, p.id) end)

local function world()
    for _, key in { "mdt_session", "mdt_reports", "mdt_alpr", "evidence" } do store.set(key, nil) end
    local w: any = { sent = {}, opened = 0, photos = 0, xp = 0, reports = {}, activity = "patrol", duty = "patrol", near = {}, pressed = {}, ok = true }
    local C: any = { LEGAL_BAC = 0.08, OFFENSES = { { text = "Exces de vitesse", fine = 180 } }, FOOT_OFFENSES = {}, STATION_RADIUS_M = 30, SEARCH_SCENARIO = 1, MOD_VERSION = "1" }
    local V: any = { tick_me = "me", area_of = function() return "vice_beach" end, plates = {}, rep = 50, pay = 10, shift = { secs = 40, xp = 5, pay = 9 },
        doc_data = function() return { dob = "01/02/1990", dl = "R1", exp = "x", reg_exp = "y" } end, show_license = function() end, show_registration = function() end,
        breath_test = function(r) r.breath_tested = true end, drug_test = function(r) r.drug_tested = true end, note = function() end, change_rep = function() end,
        is_police_car = function() return false end, is_cycle = function() return false end, delete_entity = function() end, show_finds = function() end, ai = function() end,
        radio_page = function(c) if c ~= "support" then return nil end
            return "RENFORTS", { { id = "unit", label = "Renfort", description = "x", enabled = true, value = "assist" }, { id = "bind", label = "y" }, { id = "page", label = "Unites", enabled = true, value = "units" } }, "root" end,
        radio_press = function(page, i, id, v) table.insert(w.pressed, table.concat({ page, tostring(i), id, tostring(v) }, " ")); return w.ok, "Transmis." end }
    w.C, w.V = C, V
    local function me_of(h) return w.near[h] end
    local M = { C = C, V = V, log = function(t) w.logged = t end, hint = function() end, add_xp = function(n) w.xp += n end, rand_int = function(a) return a end,
        valid = function() return true end, vehicle_of = function() return "patrol" end, driver_of = function() return "drv" end, dist_between = function(_, h) return me_of(h) end,
        nearby_vehicles = function() local l = {}; for h in w.near do table.insert(l, h) end; table.sort(l); return l end,
        on_duty = function() return true end, stop = function() return w.stop end, offer = function() return w.offer end }
    V.api_state = function() return { duty = w.duty, activity = w.activity, call_title = w.title, rank = "Officer", xp = 1, money = 2, reputation = 50, prisoners = 0 } end
    require("vcpdfr/carriere/career")({ C = C, V = V, log = M.log, hint = M.hint, add_xp = M.add_xp })
    require("vcpdfr/carriere/prosecutor")(M)
    -- ce que la page recoit, range comme dans le plugin
    w.db = { live = {} }
    local parts: any = {}
    w.take = function(m)
        table.insert(w.sent, m)
        if m.op == "live" then w.db.live[m.key] = m.value
        elseif m.op == "list" then
            if m.part == 1 then parts[m.key] = {} end
            for _, r in m.value do table.insert(parts[m.key], r) end
            if m.part == m.of then w.db.live[m.key] = parts[m.key] end
        else
            local c = w.db[m.into] or {}
            w.db[m.into] = c
            local e = c[m.id] or {}
            c[m.id] = e
            if m.op == "put" then for k, v in m.value do e[k] = v end
            else e[m.list] = e[m.list] or {}; table.insert(e[m.list], m.value) end
        end
    end
    now = w
    require("vcpdfr/radio/mdt")(M)
    function w.run(s) for _ = 1, math.ceil(s / 0.1 - 0.001) do V.update_mdt("me", 0.1) end end
    function w.up()
        vise.events.emit("vcpdfr.core.pong", "backup mdt voice")
        vise.events.emit("vcpdfr.core.mdt.db", { careers = 0 })
        vise.events.emit("vcpdfr.core.mdt.up", { port = 8765, address = "", pin = "" })
        w.run(1)
    end
    function w.ask(o) vise.events.emit("vcpdfr.core.mdt.do", o); w.run(1) end
    function w.count(c) local n = 0; for _ in w.db[c] or {} do n += 1 end return n end
    function w.one(c) for id, e in w.db[c] or {} do return e, id end return nil, nil end
    return w, V, C
end
local function ana(): any
    return { name = "Ana Ray", plate = "ABC D12", age = 30, address = "1 Rue", license = "Valid", registration = "Valid", insurance = "None", priors = { "Vol" }, warrant = true, warrant_for = "vol",
        stolen = false, owner = "Ana Ray", bac = 0.12, dui = true, breath_tested = true, checked = true }
end

T.test("mdt: sans le plugin, rien n'attend et rien ne casse", function()
    local w, V = world()
    V.show_license(ana())
    w.run(31)
    T.equal(#w.sent, 0)
    T.equal(V.mdt_open(), "Ordinateur de police indisponible.")
    T.equal(V.take_picture(), nil)
end)

T.test("mdt: les papiers n'apparaissent qu'une fois controles", function()
    local w, V = world()
    w.up()
    T.equal(w.port, 8765)
    w.stop = { stage = "stopped", record = ana(), kind = { title = "Controle" } }
    w.stop.record.checked = false
    w.run(1)
    T.equal({ w.count("people"), w.db.live.state.stop.name, w.db.live.state.stop.plate }, { 0, nil, "ABC D12" } :: any)
    V.show_license(w.stop.record)
    V.show_registration(w.stop.record)
    V.breath_test(w.stop.record)
    w.run(2)
    local p = w.db.people["Ana Ray"]
    T.equal({ p.license, p.warrant, p.priors[1], p.history[1].kind, p.history[1].bad, w.db.cars["ABC D12"].verdict }, { "Valid", true, "Vol", "breath_test", true, "warrant" } :: any)
    T.equal(V.mdt_open(), "http://localhost:8765")
    T.equal(w.opened, 1)
end)

T.test("mdt: un appel suivi de l'offre a la fin, preuves deposees", function()
    local w, V = world()
    w.up()
    w.offer = { title = "Vol", brief = "x" }
    w.run(1)
    local call, id = w.one("calls")
    T.equal({ call.status, w.db.live.state.offer }, { "offered", id })
    w.offer, w.activity, w.title = nil, "responding", "Vol"
    w.run(1)
    T.equal({ call.status, w.db.live.state.call }, { "active", id })
    V.evidence_due = function() return true end
    w.activity = "patrol"
    w.run(1)
    T.equal(call.status, "active", "tant que les preuves manquent")
    V.evidence_due = function() return false end
    w.run(1)
    T.equal(call.status, "done")
    w.offer = { title = "Rixe", brief = "x" }
    w.run(1)
    w.offer = nil
    w.run(1)
    local missed = 0
    for _, c in w.db.calls do if c.status == "missed" then missed += 1 end end
    T.equal({ w.count("calls"), missed }, { 2, 1 })
end)

T.test("mdt: le dossier, ses preuves et le jugement", function()
    local w, V = world()
    w.up()
    local r = ana()
    r.carry, r.frisked, r.evidence = { text = "un sac de cocaine", arrest = true }, true, "7"
    local uid = V.file_evidence({ id = "cocaine", name = "Cocaine", who = r.name, token = "7" }, "p1n1")
    local case = V.make_case(r)
    V.tell("arrest", r, true, case)
    V.note("booked", nil)
    w.run(2)
    local file = w.db.cases[case.mdt]
    T.equal({ file.name, file.status, file.token, #file.charges, w.db.evidence[uid].token, w.db.evidence[uid].status, w.db.evidence[uid].photo }, { "Ana Ray", "custody", "7", 3, "7", "hand", "p1n1" } :: any)
    V.tell("evidence", { { uid = uid } }, "station")
    V.prosecute(case, 1, nil)
    w.run(2)
    T.equal({ w.db.evidence[uid].status, file.status, file.severity }, { "station", "charged", 2 } :: any)
    T.truthy(file.fine >= 1500 and file.months >= 2, "une peine")
    local past = w.db.people["Ana Ray"].history
    T.equal({ past[1].kind, past[2].kind, past[2].text }, { "arrest", "verdict", "charged" })
    -- le rapport d'arrestation : une prime, une fois
    for _ = 1, 2 do w.ask({ n = 0, id = "report", value = { id = "r1", type = "arrest", title = "x", case = case.mdt } }) end
    w.ask({ n = 0, id = "report", value = { id = "r2", type = "arrest", title = "x", case = "invente" } })
    T.equal({ #w.reports, w.db.log ~= nil }, { 3, true } :: any)
    local paid = w.xp
    w.ask({ n = 0, id = "report", value = { id = "r1", type = "arrest", title = "x", case = case.mdt } })
    T.equal(w.xp, paid)
end)

T.test("mdt: la page ne fait que ce que la radio permet", function()
    local w = world()
    w.up()
    w.ask({ n = 1, id = "page", value = "support" })
    local rows = w.db.live["page:support"]
    T.equal({ #rows, rows[1].i, rows[2].page, w.db.live["title:support"].parent }, { 2, 1, "units", "root" } :: any)
    w.ask({ n = 2, id = "press", page = "support", value = { i = 1, id = "unit" } })
    w.ask({ n = 3, id = "press", page = "support", value = { id = "unit", v = "assist" } })
    T.equal(w.pressed, { "support 1 unit nil", "support nil unit assist" })
    T.equal({ w.db.live.answers[2].n, w.db.live.answers[2].ok }, { 3, true } :: any)
    -- n'importe quoi ne casse rien
    for _, o in { { id = "press" }, { id = "press", page = 4, value = "x" }, { id = "duty" }, { id = "report", value = 3 }, { id = "page", value = {} }, { n = 1 } } do w.ask(o) end
    w.ask({ n = 9, id = "fines" })
    T.equal(w.db.live.fines, { { text = "Exces de vitesse", fine = 180 } })
end)

T.test("mdt: le lecteur de plaques lit une voiture a la fois, seulement quand la page est ouverte", function()
    local w, V, C = world()
    w.up()
    local read = {}
    V.read_plate = function(h) if table.find(read, h) then return false end table.insert(read, h); V.plate_filed({ plate = h, name = "Vapid", rec = ana() }, true); return true end
    w.near = { a = 10, b = 20, loin = 90 }
    w.run(10)
    T.equal(#read, 0)
    vise.events.emit("vcpdfr.core.mdt.watched", { on = true })
    w.run(C.ALPR_EVERY_S * 4)
    T.equal(read, { "a", "b" })
    T.equal({ w.db.live.alpr[1].plate, w.db.live.alpr[1].verdict }, { "b", "warrant" })
    w.ask({ n = 1, id = "alpr", value = false })
    w.near.c = 5
    w.run(C.ALPR_EVERY_S * 2)
    T.equal(#read, 2)
end)

T.test("mdt: les messages tiennent dans un evenement, les longues listes passent en morceaux", function()
    local w, V = world()
    w.up()
    V.radio_page = function() local l = {}; for i = 1, 60 do l[i] = { id = "mission", label = "Mission " .. i, description = string.rep("é", 90), enabled = true, value = "m" .. i } end return "MISSIONS", l, "central" end
    w.ask({ n = 1, id = "page", value = "missions" })
    w.run(2)
    T.equal(#w.db.live["page:missions"], 60)
    local most = 0
    for _, m in w.sent do
        if m.op == "list" then
            local n = 0
            for _, r in m.value do for k, v in r do n += #k + 6 + #tostring(v) end end
            most = math.max(most, n)
        end
    end
    T.truthy(most > 1000 and most < 3800, most)
end)
