-- @sans-script-principal
-- Apres le combat : Y fouille la personne au sol, Y encore l'arrete. Morte ou assommee, elle est relevee, desarmee, menottee.
local T = require("vise_test")

local function world()
    local w: any = { at = { me = { 0, 0 }, ped = { 0, 1.5 }, cop = { 0, 9 } }, state = { ped = "dead" }, calls = {}, hints = {}, peds = { "ped" }, custody = {}, seed = 3, wakes = 1, fights = {} }
    local C: any = { ANIMAL_MODELS = {} }
    local V: any = { nearby_peds = function() return table.clone(w.peds) end, result = function() end, keep_driver = function(_, on) w.kept = on end,
        clear_weapons = function(h) w.disarmed = h end, release_actor = function(h) w.released = h end }
    w.C, w.V = C, V
    V.ai = function(_, n) table.insert(w.calls, n)
        if n == "PED::RESURRECT_PED" or n == "PED::_REMOVE_KNOCKED_OUT_STATE" then
            w.wakes -= 1
            if w.wakes <= 0 then w.state.ped = "up" end
        end
        return true
    end
    V.record_for = function() return { name = "Ana Ray" } end
    local M: any = { C = C, V = V, log = function() end, hint = function(_, text) table.insert(w.hints, text) end,
        call = function(n, _, a)
            table.insert(w.calls, n)
            local st = w.state[a]
            if n == "PED::IS_PED_INCAPACITATED" then return true, st == "out" end
            if n == "PED::IS_PED_RAGDOLL" then return true, w.limp == true end
            if n == "PED::IS_PED_IN_COMBAT" then return true, w.fights[a] == true end
            if n == "ENTITY::GET_ENTITY_MODEL" then return true, "0xCD" end
            return true
        end,
        valid = function(h) return w.at[h] ~= nil end, pos = function(h) local p = w.at[h]; return p[1], p[2], 0 end,
        dist_between = function(a, b) local p, q = w.at[a], w.at[b]; return math.sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2) end,
        vehicle_of = function() return nil end, is_dead = function(h) return w.state[h] == "dead" end, is_cop_quiet = function(h) return h == "cop" end,
        player_ped = function() return "me" end, stop = function() return w.stop end, show_hud = function() return true end,
        taken = function(h) return #w.custody > 0 and w.custody[1].driver == h end, custody = function(s) table.insert(w.custody, s) end,
        rand = function() w.seed = (w.seed * 16807) % 2147483647; return (w.seed - 1) / 2147483646 end }
    require("vcpdfr/controles/downed")(M)
    require("vcpdfr/controles/search")(M)
    function w.run(s) for _ = 1, math.ceil(s / 0.05 - 0.001) do V.update_search("me", 0.05) end end
    function w.count(n) local c = 0; for _, x in w.calls do if x == n then c += 1 end end; return c end
    function w.searched() w.run(0.3); T.truthy(V.body_button("me")); w.run(V.finds.work + 0.4) end
    return w, V, C
end

T.test("au sol: Y fouille, puis Y arrete, morte ou assommee", function()
    for _, how in { "dead", "out" } do
        local w, V = world()
        w.state.ped, w.fights.ped = "up", true
        w.run(0.3) -- le combat
        T.equal({ V.search_near, V.arrest_near }, {}, "debout")
        w.state.ped = how
        w.run(0.3)
        T.equal({ V.search_near, V.arrest_near }, { "ped" })
        T.truthy(V.body_button("me"))
        T.equal({ V.finds ~= nil, V.raising }, { true })
        w.run(V.finds.work + 0.4)
        T.equal({ V.search_near == nil, V.arrest_near }, { true, "ped" })
        T.truthy(V.body_button("me"))
        T.equal({ V.finds, w.disarmed, w.released, w.kept }, { nil, "ped", "ped", true } :: any)
        T.equal(w.count("PED::RESURRECT_PED"), if how == "dead" then 1 else 0)
        T.equal(#w.custody, 0, "d'abord debout")
        w.run(0.8)
        T.equal(#w.custody, 1)
        local s = w.custody[1]
        T.equal({ s.driver, s.vehicle, s.foot, s.record.name, s.record.attacked, s.record.frisked }, { "ped", "ped", true, "Ana Ray", true, true })
        w.run(0.5)
        T.equal({ V.raising, V.search_near, V.arrest_near }, {}, "un prisonnier comme les autres")
    end
end)

T.test("au sol: sans attaque, pas de motif invente", function()
    local w, V = world()
    w.searched()
    V.body_button("me")
    w.run(0.8)
    T.equal(w.custody[1].record.attacked, nil)
end)

T.test("au sol: le jeu tarde, puis refuse", function()
    local w, V, C = world()
    w.wakes = 3
    w.searched()
    V.body_button("me")
    w.run(C.RAISE_AGAIN_S * 2 + 1)
    T.equal({ w.count("PED::RESURRECT_PED"), #w.custody }, { 3, 1 })
    w, V = world()
    w.wakes = 99
    w.searched()
    V.body_button("me")
    w.run(C.RAISE_AGAIN_S * C.RAISE_TRIES + 0.5)
    T.equal({ w.count("PED::RESURRECT_PED"), #w.custody, V.raising == nil, w.kept }, { C.RAISE_TRIES, 0, true, false } :: any)
    T.equal(w.hints[#w.hints], "La personne ne reprend pas connaissance.")
end)

T.test("au sol: encore molle, on attend un peu avant les menottes, pas pour toujours", function()
    local w, V = world()
    w.searched()
    V.body_button("me")
    w.limp = true
    w.run(2)
    T.equal(#w.custody, 0)
    w.run(3.5)
    T.equal(#w.custody, 1)
end)

T.test("au sol: pas d'arrestation pendant un autre controle, et le collegue plus proche garde Y", function()
    local w, V = world()
    w.searched()
    w.stop = { driver = "cop", stage = "pursuit", record = {} }
    w.run(0.3)
    T.equal(V.arrest_near, nil)
    T.equal(V.arrest_down("me", "ped", {}), false)
    w.stop = nil
    V.talk_ready, V.cop_near = true, "cop"
    w.run(0.3)
    T.equal(V.arrest_near, "ped", "le corps est plus pres que le collegue")
    w.at.cop = { 0.5, 0 }
    w.run(0.3)
    T.equal(V.arrest_near, nil, "Y parle au collegue")
end)
