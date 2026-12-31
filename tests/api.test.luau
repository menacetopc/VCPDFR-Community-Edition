-- @sans-script-principal
-- L'interface pour les autres mods (docs/API.md) : appels ajoutes, etat, evenements, controle des plugins.
local T = require("vise_test")

local function world()
    local w: any = { duty = true, prisoners = {}, hints = {}, events = {} }
    local C: any = { CALLOUTS = { { id = "traffic" } }, SWAT_CALLOUTS = {}, NATIVE_WEAPONS = { pistol = {}, smg = {} }, MOD_VERSION = "1.0.0" }
    local V: any = { duty_mode = "patrol", pay = 750, rep = 50 }
    w.C, w.V = C, V
    require("vcpdfr/technique/api")({ C = C, V = V, log = function(m) w.log = m end, hint = function(...) table.insert(w.hints, { ... }) end,
        on_duty = function() return w.duty end, stop = function() return w.stop end, offer = function() return w.offer end,
        xp = function() return 300 end, rank = function() return "Officer I" end, prisoners = function() return w.prisoners end })
    function w.run(s) for _ = 1, math.ceil(s / 0.3) do V.update_api(0.3) end end
    for _, name in { "duty", "call", "stop", "arrest", "custody", "ready" } do
        vise.events.on("vcpdfr." .. name, function(p) table.insert(w.events, { name, p }) end)
    end
    return w
end
local function ask(name, ...) return vise.exports.call("vcpdfr." .. name, ...) end
local GOOD = { title = "Diebstahl am Hafen", brief = "Ein Mann stiehlt Kisten.", on_foot = true, crime = "theft", places = { "shop" } }

T.test("api: un appel ajoute arrive dans le catalogue, une fois, et repart", function()
    local w = world()
    T.truthy(ask("register_callout", "harbor.theft", GOOD))
    T.equal(#w.C.CALLOUTS, 1, "pas pendant l'appel de l'autre mod")
    w.run(0.3)
    T.equal({ #w.C.CALLOUTS, w.C.CALLOUTS[2].id, #w.C.SWAT_CALLOUTS }, { 2, "harbor.theft", 0 })
    T.truthy(GOOD.id == nil, "la table de l'autre mod n'est pas touchee")
    T.truthy(ask("register_callout", "harbor.theft", { title = "Fusillade", brief = "Des tirs au port.", places = { "shop" }, require_place = true, shootout = { 3, 0 }, weapons = { "smg" } }))
    w.run(0.3)
    T.equal({ #w.C.CALLOUTS, w.C.CALLOUTS[2].title, #w.C.SWAT_CALLOUTS }, { 2, "Fusillade", 1 })
    T.truthy(ask("remove_callout", "harbor.theft"))
    w.run(0.3)
    T.equal({ #w.C.CALLOUTS, #w.C.SWAT_CALLOUTS, ask("remove_callout", "harbor.theft"), ask("remove_callout", "traffic") }, { 1, 0, false, false })
end)

T.test("api: un appel mal ecrit est refuse avec la raison", function()
    local w = world()
    local function bad(id, change)
        local call = table.clone(GOOD)
        for k, v in change do call[k] = v end
        local ok, why = ask("register_callout", id, call)
        T.truthy(ok == false and type(why) == "string", tostring(why))
    end
    bad("theft", {})
    bad("Harbor.Theft", {})
    for _, change in { { wieght = 1 }, { title = "" }, { weight = "1" }, { weight = 0 / 0 }, { flee = 2 }, { places = { "moon" } }, { places = {} },
        { crime = "murder" }, { on_foot = false, crime = "theft", shootout = { 9, 0 } }, { shootout = { 2, 0 } }, { weapons = { "rocket" } },
        { scene = "fire" }, { twists = { {} } }, { moods = { flee_early = 3 } }, { carry_item = {} } } do
        bad("harbor.theft", change)
    end
    T.equal(ask("register_callout", "harbor.theft", nil), false)
    w.run(1)
    T.equal(#w.C.CALLOUTS, 1)
end)

T.test("api: etat et evenements d'une intervention", function()
    local w = world()
    w.run(0.6)
    local s = ask("state")
    T.equal({ s.duty, s.activity, s.rank, s.xp, s.money, s.reputation, s.prisoners }, { "patrol", "patrol", "Officer I", 300, 750, 50, 0 })
    w.offer = { id = "traffic", title = "Infraction" }
    w.run(0.3)
    w.offer = nil
    w.stop = { stage = "stopped", kind = { id = "traffic", title = "Infraction" }, record = { name = "Ana Ray" } }
    w.run(0.3)
    w.stop.cuffed = true
    w.run(0.3)
    w.stop, w.prisoners = nil, { {} }
    w.run(0.3)
    w.duty = false
    w.run(0.3)
    local names = {}
    for _, e in w.events do table.insert(names, e[1]) end
    T.equal(names, { "call", "call", "stop", "arrest", "call", "stop", "custody", "duty", "call" })
    T.equal({ w.events[1][2].activity, w.events[1][2].call, w.events[4][2].name, w.events[6][2].stage, w.events[8][2].duty }, { "offer", "traffic", "Ana Ray", "over", "off" })
end)

T.test("api: demander un appel et afficher un message", function()
    local w = world()
    T.equal({ ask("request_callout", "traffic"), ask("request_callout", "nope") }, { true, false })
    w.run(0.3)
    T.equal(w.V.test.kind, "traffic")
    w.duty = false
    T.equal(ask("request_callout", "traffic"), false)
    for i = 1, 6 do T.equal(ask("notify", "Hafen", "Nachricht", 99), i <= w.C.API_NOTICES) end
    w.run(0.3)
    T.equal({ #w.hints, w.hints[1][3] }, { w.C.API_NOTICES, 15 })
end)

T.test("api: controle des plugins, une annonce", function()
    local w = world()
    T.equal(ask("health").gear, "wait")
    vise.events.emit("vcpdfr.core.pong", "teleport")
    vise.events.emit("vcpdfr.gear.pong", { version = "1.0.0", game = false })
    w.run(3)
    T.equal(#w.events, 0)
    w.run(w.C.HEALTH_WAIT_S)
    T.equal(#w.events, 1)
    local h = w.events[1][2]
    T.equal({ h.core, h.gear, h.ui, h.version }, { "ok", "wrong game version", "missing", "1.0.0" })
end)
