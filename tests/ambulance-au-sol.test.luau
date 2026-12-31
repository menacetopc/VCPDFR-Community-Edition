-- @sans-script-principal
-- L'ambulance vient pour la personne menottee au sol : le medecin y va, s'en occupe, et l'emmene dans l'ambulance.
local T = require("vise_test")

local function world()
    local w: any = { at = { me = { 0, 0 }, patient = { 0, 20 }, medic = { 0, 0 }, car = { 0, 0 } }, inside = { medic = "car" }, calls = {}, hints = {}, taken = {}, gone = {} }
    local C: any = { COLOR_WHITE = 1, SEARCH_SCENARIO = 9 }
    local V: any = { store = { get = function() end, set = function() end }, say = function() end, keep_driver = function() end, ai = function(_, n) table.insert(w.calls, n) return true end,
        retire_service = function(car, ped, passenger) w.left = { car, ped, passenger } end, delete_entity = function(h) table.insert(w.gone, h); w.at[h] = nil end,
        patient_taken = function(e) table.insert(w.taken, e) end, shop_dress_cancel = function() end }
    w.C, w.V = C, V
    local M = setmetatable({ C = C, V = V, GameUI = {}, log = function(m) w.log = m end, hint = function(_, t) table.insert(w.hints, t) end,
        call = function(n, _, a, b)
            table.insert(w.calls, n)
            if n == "PED::_WARP_PED_OUT_OF_VEHICLE" then w.inside[a] = nil end
            if n == "TASK::TASK_GO_TO_ENTITY" then w.walks = b end
            if n == "PED::SET_PED_INTO_VEHICLE" and not (a == "patient" and w.dead) then w.inside[a] = b end
            if n == "TASK::TASK_ENTER_VEHICLE" and w.slow ~= true then w.inside[a] = b end
            if n == "ENTITY::GET_ENTITY_FORWARD_VECTOR" then return true, 0, 1, 0 end
            return true
        end, valid = function(h) return w.at[h] ~= nil end, pos = function(h) return w.at[h][1], w.at[h][2], 0 end, vehicle_of = function(h) return w.inside[h] end,
        dist_between = function(a, b) local p, q = w.at[a], w.at[b]; return math.sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2) end, is_dead = function() return false end,
        stop = function() return nil end, handle_buf = function(h) return h end, remove_blip = function() end, follow_blip = function() return 1 end,
        speed = function() return 0 end, rand = function() return 0.5 end, pick = function(t) return t[1] end }, { __index = function() return function() end end })
    require("vcpdfr/missions/scene")(M)
    function w.run(s)
        for _ = 1, math.ceil(s / 0.1 - 0.001) do
            if w.walks == "patient" and w.inside.medic == nil and w.stuck ~= true then w.at.medic[2] = math.min(w.at.medic[2] + 0.3, 19) end
            V.update_services("me", 0.1)
        end
    end
    function w.arrived()
        local e: any = { ped = "patient", name = "Ana Ray" }
        V.next_patient = function() return if e.coming then nil else e end
        V.request_service("me", "ems")
        local sv = V.services[1]
        T.equal({ sv.patient == e, e.coming, sv.y }, { true, true, 20 }, "elle vient a la personne, pas a l'agent")
        local u = sv.units.ems
        u.phase, u.t, u.car, u.ped = "work", 0, "car", "medic"
        return e, u
    end
    return w, V, C
end

T.test("ambulance: le medecin va a la personne, la soigne et repart avec elle", function()
    local w, V, C = world()
    local e = w.arrived()
    w.run(3)
    T.equal({ #w.taken, e.loading }, { 0 })
    w.run(6 + C.EMS_CARE_S)
    T.equal({ w.taken[1] == e, w.inside.patient, w.inside.medic }, { true, "car", "car" } :: any)
    T.equal(w.left, { "car", "medic", "patient" })
    T.equal(#V.services, 0)
    T.truthy(table.find(w.hints, "On s'occupe de Ana Ray.") ~= nil)
end)

T.test("ambulance: une personne que le jeu ne peut pas asseoir disparait avec elle, un medecin bloque ne bloque rien", function()
    local w, V, C = world()
    w.dead, w.stuck, w.slow = true, true, true
    w.arrived()
    w.run(C.VAN_BOARD_S * 2 + C.EMS_CARE_S + 3)
    T.equal({ #w.taken, w.gone[1], w.left[2], w.left[3], #V.services }, { 1, "patient", "medic", nil, 0 } :: any)
    T.equal(w.inside.medic, "car")
end)

T.test("ambulance: si elle ne peut pas venir, on peut la rappeler", function()
    local w, V = world()
    local e, u = w.arrived()
    w.at.medic = nil
    w.run(0.2)
    T.equal({ e.coming, u.phase, #V.services }, { nil, "failed", 0 } :: any)
    T.equal(V.next_patient(), e)
end)
