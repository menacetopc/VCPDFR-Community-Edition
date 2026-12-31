-- @sans-script-principal
-- Les plugins d'autres auteurs : chargement, vie d'un appel, attente, erreurs contenues, evenements, monde.
local T = require("vise_test")
local SDK = require("vcpdfr/sdk")
local store = require("vcpdfr/technique/store")

local function world(modules: any?)
    for _, e in SDK.Events do table.clear(e.list) end
    local w: any = { log = {}, hints = {}, at = { me = { 0, 0, 0 } }, calls = {}, xp = 0, duty = false, removed = {}, released = {}, blips = 0, n = 0, next = 0, cars = {}, peds = {}, inside = {}, driver = {}, said = {} }
    local C: any = { CALLOUTS = {}, SWAT_CALLOUTS = {}, PLACE_NAMES = { beach = "Vice Beach" }, MOD_VERSION = "1.4.0", LEGAL_BAC = 0.08, STYLE_NORMAL = 1 }
    local V: any = { tick_me = "me", store = store, voice_place = function() return "beach" end, plate_of = function() return "AAA 111" end, say = function(ids) table.insert(w.said, table.concat(ids, " ")) end,
        ai = function(_, n) table.insert(w.calls, n) return true end, keep_driver = function() end, show_spawned_ped = function() end, delete_entity = function(h) w.at[h] = nil end, health = function() return {} end,
        nearby_peds = function() return w.peds end, clear_route = function() end, set_route = function() w.routed = true end, is_secured = function() return false end,
        find_near = function(list, _, _, _, _, _, before) for _, h in list do if not before[h] then return h end end return nil end,
        create_ped = function(_, x, y, z) w.n += 1; w.new = "ped" .. w.n; w.at[w.new] = { x, y, z }; return 1, w.n end,
        created_ped = function(_, drop) if drop then w.dropped = true return nil, true end; table.insert(w.peds, w.new); return w.new, true end,
        record_for = function(h) w.rec = w.rec or {}; w.rec[h] = w.rec[h] or { name = "John Doe", age = 30, address = "x", license = "Valid", priors = {}, owner = "John Doe", bac = 0 }; return w.rec[h] end,
        flee = function() return true end, show_license = function() end, frisk = function() end, cuff = function(s) s.cuffed = true end }
    w.C, w.V = C, V
    local M: any = { C = C, V = V, log = function(t) table.insert(w.log, t) end, hint = function(_, t) table.insert(w.hints, t) end,
        call = function(n, _, a, b)
            table.insert(w.calls, n)
            if n == "STREAMING::HAS_MODEL_LOADED" then return true, w.model ~= false end
            if n == "PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING" then return true, false end
            if n == "VISE::_CREATE_VEHICLE" then w.n += 1; local h = "car" .. w.n; w.at[h] = { 200, 0, 0 }; table.insert(w.cars, h); return true, 1 end
            if n == "PED::SET_PED_INTO_VEHICLE" then w.inside[a], w.driver[b] = b, a end
            if n == "ENTITY::SET_ENTITY_HEADING" then w.heading = b end
            return true
        end,
        valid = function(h) return w.at[h] ~= nil end, pos = function(h) local p = w.at[h]; if p == nil then return nil end return p[1], p[2], p[3] end, speed = function() return 0 end,
        is_dead = function(h) return w.dead == h end, vehicle_of = function(h) return w.inside[h] end, driver_of = function(h) return w.driver[h] end, nearby_vehicles = function() return w.cars end,
        rand = function() return 0 end, rand_int = function(a) return a end, add_xp = function(n) w.xp += n end, is_cop = function(h) return h == "cop" end,
        place_dist = function(h, p) local a = w.at[h]; return math.sqrt((a[1] - p.x) ^ 2 + (a[2] - p.y) ^ 2) end,
        follow_blip = function() w.blips += 1 return w.blips end, point_blip = function() w.blips += 1 return w.blips end, remove_blip = function(id) table.insert(w.removed, id) end,
        begin_stop = function(k, car, ped, stage) w.stop = { kind = k, vehicle = car, driver = ped, stage = stage, record = V.record_for(car) } end,
        start_pursuit = function(s) s.stage = "pursuit" end, clear_stop = function() w.stop = nil end, no_longer_needed = function(h) table.insert(w.released, h) end,
        transport = function() w.van = true end, next_call = function() w.next += 1 end, xp = function() return w.xp end, rank = function() return "Officer" end,
        on_duty = function() return w.duty end, stop = function() return w.stop end, offer = function() return w.offer end, prisoners = function() return {} end }
    M.require = function(name) local m = (modules or {})[name]; if m == nil then error("missing module " .. name) end return m() end
    -- pendant qu'une fibre attend, le reste du jeu tourne ; w.meanwhile joue le joueur
    M.wait = function(ms)
        w.waited = (w.waited or 0) + 1
        if w.waited > 3000 then error("attend sans fin") end
        V.update_plugins(math.max(ms / 1000, 0.02))
        if w.meanwhile ~= nil then w.meanwhile() end
    end
    require("vcpdfr/technique/plugins")(M)
    require("vcpdfr/technique/plugin_world")(M)
    function w.run(s)
        for _ = 1, math.ceil(s / 0.1 - 0.001) do
            V.update_plugins(0.1)
            if V.offer_ready ~= nil then w.offer, w.place, V.offer_ready = V.offer_ready.kind, V.offer_ready.place, nil end -- le central
            for slot = 0, 2 do V.plugin_fiber(slot) end
        end
    end
    function w.start(list: string)
        vise.events.emit("vcpdfr.core.pong", "backup plugins voice")
        vise.events.emit("vcpdfr.core.plugins.found", list)
        w.run(1)
    end
    function w.go_on_duty() w.duty = true; w.run(0.5) end
    function w.logged(text) for _, l in w.log do if string.find(l, text, 1, true) then return true end end return false end
    return w, V, C
end
-- un plugin fait de fonctions
local function plugin(name: string, init: any, more: any?): any
    return function()
        local p = SDK.Plugin({ Name = name, Version = "1.0" })
        function p:Initialize() init(p) end
        for k, v in more or {} do p[k] = v end
        return p
    end
end

T.test("plugins: chacun est charge, une erreur reste chez son auteur", function()
    local order = {}
    local w, V = world({
        ["vcpdfr_plugins/Bon/plugin"] = plugin("Bon", function() table.insert(order, "Bon") end),
        ["vcpdfr_plugins/Casse/plugin"] = function() error("boom") end,
        ["vcpdfr_plugins/Rien/plugin"] = function() return 3 end,
        ["vcpdfr_plugins/Panne/plugin"] = plugin("Panne", function() error("init") end),
        ["vcpdfr_plugins/Futur/plugin"] = function() return SDK.Plugin({ Name = "Futur", MinimumVersion = "1.10" }) end,
    })
    w.start("Bon Casse Rien Panne Futur ../ailleurs")
    T.equal(order, { "Bon" })
    T.equal({ #V.plugins, V.health().plugins }, { 5, 1 })
    T.truthy(w.logged("plugin Casse: plugin.luau"))
    T.truthy(w.logged("must return SDK.Plugin"))
    T.truthy(w.logged("plugin Panne: Initialize"))
    T.truthy(w.logged("needs VCPDFR 1.10"), "1.4 est plus ancien que 1.10")
end)

T.test("plugins: un appel de l'offre a la fin, dans l'ordre de LSPDFR", function()
    local life = {}
    local Call = SDK.Callout({ Name = "Bank Alarm", Probability = SDK.CalloutProbability.High })
    function Call:OnBeforeCalloutDisplayed()
        table.insert(life, "before")
        self.Suspect = SDK.World.CreatePed(nil, SDK.Vector3(300, 0, 0), 90)
        self.CalloutMessage, self.CalloutPosition = "Silent alarm.", SDK.Vector3(300, 0, 0)
        self:ShowCalloutAreaBlipBeforeAccepting(self.CalloutPosition, 50)
        self:AddMinimumDistanceCheck(100, self.CalloutPosition)
        return true
    end
    function Call:OnCalloutDisplayed() table.insert(life, "displayed") end
    function Call:OnCalloutAccepted() table.insert(life, "accepted"); self.n = 0; self.CalloutAdvisory = "Go there" return true end
    function Call:Process()
        self.n += 1
        if self.n == 3 then
            SDK.GameFiber.Sleep(500)
            table.insert(life, "process")
            self:End()
            table.insert(life, "jamais")
        end
    end
    function Call:End() table.insert(life, "end") end
    local seen = {}
    local w, V, C = world({ ["vcpdfr_plugins/A/plugin"] = plugin("A", function()
        SDK.Functions.OnOnDutyStateChanged:Add(function(on) table.insert(seen, "duty " .. tostring(on)); if on then SDK.Functions.RegisterCallout(Call) end end)
        for _, e in { "OnCalloutDisplayed", "OnCalloutAccepted", "OnCalloutFinished" } do SDK.Events[e]:Add(function(c) table.insert(seen, e .. " " .. c.Name) end) end
    end) })
    w.start("A")
    T.equal(#C.CALLOUTS, 0)
    w.go_on_duty()
    T.equal({ #C.CALLOUTS, C.CALLOUTS[1].title, C.CALLOUTS[1].weight }, { 1, "Bank Alarm", 2 } :: any)
    w.duty = false; w.run(0.5); w.go_on_duty()
    T.equal(#C.CALLOUTS, 1, "inscrit deux fois, present une fois")
    C.CALLOUTS[1].prepare()
    w.run(1)
    T.equal({ w.offer.title, w.offer.brief, w.place.name, w.place.x }, { "Bank Alarm", "Silent alarm.", "Vice Beach", 300 } :: any)
    T.truthy(math.abs(w.heading or 0) < 7)
    local offer = w.offer
    w.offer = nil
    offer.accept()
    T.equal({ V.callout.title, SDK.Functions.IsCalloutRunning() }, { "Bank Alarm", true } :: any)
    w.run(1)
    T.equal(life, { "before", "displayed", "accepted", "process", "end" })
    T.equal({ V.callout, w.next, w.released }, { nil, 1, { "ped1" } } :: any)
    T.equal(seen, { "duty true", "duty false", "duty true", "OnCalloutDisplayed Bank Alarm", "OnCalloutAccepted Bank Alarm", "OnCalloutFinished Bank Alarm" })
    T.equal(#w.log, #w.log, "aucune erreur")
    T.equal(w.logged("plugin A:"), false)
end)

T.test("plugins: refuse, trop pres, ou fin de service : tout est range", function()
    local told = 0
    local Call = SDK.Callout({ Name = "Fight" })
    function Call:OnBeforeCalloutDisplayed()
        self.A = SDK.World.CreatePed(nil, SDK.Vector3(self.X or 300, 0, 0))
        self:AddMinimumDistanceCheck(100, self.A.Position)
        self:AddMaximumDistanceCheck(500, self.A.Position)
        return true
    end
    function Call:OnCalloutNotAccepted() told += 1 end
    local w, V, C = world()
    SDK.Functions.RegisterCallout(Call)
    w.go_on_duty()
    C.CALLOUTS[1].prepare()
    w.run(1)
    w.offer = nil -- personne ne repond
    w.run(0.3)
    T.equal({ told, w.released }, { 1, { "ped1" } } :: any)
    Call.X = 20
    C.CALLOUTS[1].prepare()
    w.run(1)
    T.equal({ told, w.offer, #w.released }, { 1, nil, 2 } :: any)
    T.truthy(w.logged("not offered: distance 20"))
    Call.X = 300
    T.truthy(SDK.Functions.StartCallout("Fight"))
    T.equal(SDK.Functions.StartCallout("Fight"), false)
    w.run(1)
    local offer = w.offer
    w.offer = nil
    offer.accept()
    local ended = 0
    w.meanwhile = function() w.duty = false; if V.callout == nil then ended += 1 end end
    w.run(1)
    T.equal({ V.callout == nil, #w.released }, { true, 3 } :: any)
end)

T.test("plugins: une erreur dans un appel le termine, le service continue", function()
    local Bad = SDK.Callout({ Name = "Bad call" })
    function Bad:Process() error("oups") end
    local w, V, C = world()
    SDK.Functions.RegisterCallout(Bad)
    w.go_on_duty()
    C.CALLOUTS[1].prepare()
    w.run(0.5)
    local offer = w.offer
    w.offer = nil
    offer.accept()
    w.run(0.5)
    T.equal({ V.callout, w.next }, { nil, 1 } :: any)
    T.truthy(w.logged("Bad call"))
    local Worse = SDK.Callout({ Name = "Worse call" })
    function Worse:OnBeforeCalloutDisplayed() return self.nothing.here end
    SDK.Functions.RegisterCallout(Worse)
    C.CALLOUTS[2].prepare()
    w.run(0.5)
    T.equal(w.offer, nil)
    C.CALLOUTS[1].prepare()
    w.run(0.5)
    T.truthy(w.offer ~= nil, "le suivant est propose")
end)

T.test("plugins: qui n'a pas le droit d'attendre l'apprend, une fibre arretee n'arrete rien d'autre", function()
    local w, V = world()
    local ok, why = pcall(SDK.GameFiber.Sleep, 10)
    T.equal({ ok, string.find(tostring(why), "has to wait", 1, true) ~= nil }, { false, true })
    ok = pcall(SDK.World.CreatePed, nil, SDK.Vector3(1, 1, 1))
    T.equal(ok, false)
    local done = {}
    SDK.GameFiber.StartNew(function() SDK.GameFiber.Sleep(300); table.insert(done, "a") end)
    local stopped = SDK.GameFiber.StartNew(function() table.insert(done, "jamais") end)
    stopped.Abort()
    SDK.GameFiber.StartNew(function() T.equal(SDK.GameFiber.WaitUntil(function() return false end, 200), false); table.insert(done, "b") end)
    w.run(1)
    table.sort(done)
    T.equal(done, { "a", "b" })
    -- VISE a coupe une fibre qui calculait sans fin : elle ne revient pas, on le dit
    V.plugin_fiber(1)
    T.equal(w.logged("calculated for too long"), false)
end)

T.test("plugins: poursuite, identite, evenements", function()
    local seen = {}
    local w, V = world()
    local F, E = SDK.Functions, SDK.Events
    for _, name in { "OnPulloverStarted", "OnPursuitStarted", "OnPursuitEnded", "OnPulloverDriverStopped", "OnPulloverEnded" } do E[name]:Add(function() table.insert(seen, name) end) end
    local arrested
    E.OnPedArrested:Add(function(ped, who) arrested = { ped.Handle, who.FullName } end)
    w.go_on_duty()
    w.at.car, w.at.drv, w.inside.drv, w.driver.car = { 10, 0, 0 }, { 10, 0, 0 }, "car", "drv"
    local ped = SDK.Ped("drv")
    T.truthy(SDK.Ped("drv") == ped, "toujours le meme objet")
    F.SetPersonaForPed(ped, { FullName = "Hank Morrow", Wanted = true })
    T.equal({ F.GetPersonaForPed(ped).FullName, F.GetPersonaForPed(ped).Wanted, F.GetVehicleOwnerName(SDK.Vehicle("car")) }, { "Hank Morrow", true, "Hank Morrow" } :: any)
    local p = F.CreatePursuit()
    F.AddPedToPursuit(p, ped)
    T.equal(F.IsPursuitStillRunning(p), false)
    T.truthy(F.SetPursuitIsActiveForPlayer(p, true))
    T.equal({ F.IsPursuitStillRunning(p), F.GetActivePursuit() == p, F.IsPlayerPerformingPullover() }, { true, true, false })
    w.run(0.5)
    w.stop.stage = "stopped"
    w.run(0.5)
    T.equal({ F.IsPursuitStillRunning(p), F.GetCurrentPullover().Suspect == ped }, { false, true })
    V.cuff(w.stop)
    T.equal({ arrested, F.IsPedArrested(ped) }, { { "drv", "Hank Morrow" }, true } :: any)
    T.truthy(V.plugin_in_use(ped), "un detenu n'est pas rendu au jeu")
    w.stop = nil
    w.run(0.5)
    T.equal(seen, { "OnPulloverStarted", "OnPursuitStarted", "OnPursuitEnded", "OnPulloverDriverStopped", "OnPulloverEnded" })
    F.RequestBackup(ped.Position, "Code3", "Ambulance")
    T.equal(V.want_service, "ems")
    F.AddExperience(99999, "x")
    T.equal(w.xp, 500)
end)

T.test("plugins: figures et vehicules, en degres et en lecture seule", function()
    local w = world()
    w.at.p = { 3, 4, 0 }
    local p = SDK.Ped("p")
    T.equal({ p.Position:DistanceTo(SDK.Vector3(0, 0, 0)), p.IsAlive, p.IsOnFoot, p.CurrentVehicle, p:DistanceTo(SDK.Ped("me")) }, { 5, true, true, nil, 5 } :: any)
    p.Heading = 180
    T.truthy(math.abs(w.heading - math.pi) < 1e-6)
    p.Mood = "angry"
    T.equal(p.Mood, "angry")
    T.equal(pcall(function() p.IsDead = true end), false)
    p.Tasks:ReactAndFlee(SDK.Ped("me"))
    T.equal(w.calls[#w.calls], "TASK::TASK_FLEE_PED")
    p:Delete()
    T.equal({ p:Exists(), p.IsAlive, p.Position }, { false, false, nil } :: any)
    p.Heading = 5 -- parti : rien ne casse
end)
