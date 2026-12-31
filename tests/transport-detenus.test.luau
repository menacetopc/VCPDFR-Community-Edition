-- @sans-script-principal
-- Le transport de detenus prend toujours le detenu : loin de la route, sans siege arriere, bloque en chemin.
local T = require("vise_test")

local function world()
    local w: any = { at = { me = { 0, 0 }, p = { 30, 0 }, cop = { 0, 90 }, van = { 0, 90 } }, inside = { cop = "van" }, seats = { [1] = true, [2] = true }, max = 3, calls = {}, logs = {}, gone = {}, goal = {}, booked = 0, walkers = { p = true, cop = true } }
    local C: any = { COLOR_WHITE = 1, SEARCH_SCENARIO = 9, SEAT_FREE_NATIVE = "SEAT_FREE", STYLE_URGENT = 1 }
    local V: any = { store = { get = function() end, set = function() end }, say = function() end, keep_driver = function() end, shop_dress_cancel = function() end, unjam = function() return false end,
        ai = function(_, n, _, _, _, x, y) if n == "TASK::TASK_VEHICLE_DRIVE_TO_COORD" then w.drive = { x, y } end return true end,
        retire_service = function(car, ped, passenger, seat) w.left = { car, ped, passenger, seat } end, delete_entity = function(h) table.insert(w.gone, h); w.at[h] = nil end,
        park_road_node = function(_, y) return { 0, y, 0, 90 } end, -- la route est la ligne x = 0
        jump_to_far = function(car, spot) w.jump = spot; w.at[car] = { spot[1], spot[2] }; return 0 end, cuffs_busy = function() return w.cuffing == true end }
    w.C, w.V = C, V
    local function away(a, b) local p, q = w.at[a], w.at[b]; return math.sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2) end
    local M = setmetatable({ C = C, V = V, GameUI = {}, log = function(m) table.insert(w.logs, m) end, hint = function(_, t) w.hint = t end,
        call = function(n, _, a, b, c, d)
            table.insert(w.calls, n .. " " .. tostring(a))
            if n == "PED::_WARP_PED_OUT_OF_VEHICLE" then w.inside[a] = nil; w.at[a] = { w.at.van[1] + 2, w.at.van[2] } end
            if n == "TASK::TASK_GO_TO_ENTITY" then w.goal[a] = b end
            if n == "TASK::TASK_STAND_STILL" then w.goal[a] = nil end
            if n == "VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS" then return true, w.max end
            if n == "SEAT_FREE" then return true, w.seats[b] == true or (b == 0 and w.cab ~= false) end
            if n == "TASK::TASK_ENTER_VEHICLE" and not w.no_enter and (d == -1 or w.seats[d]) then w.inside[a] = b end
            if n == "PED::SET_PED_INTO_VEHICLE" and (c == -1 or w.seats[c] or (c == 0 and w.cab ~= false)) then w.inside[a] = b; w.seat = if a == "p" then c else w.seat end
            return true
        end, valid = function(h) return w.at[h] ~= nil end, pos = function(h) return w.at[h][1], w.at[h][2], 0 end, vehicle_of = function(h) return w.inside[h] end,
        dist_between = away, is_dead = function() return false end, stop = function() return nil end, handle_buf = function(h) return h end, remove_blip = function() end, follow_blip = function() return 1 end,
        speed = function(h) return if h == "p" then (if w.goal.p ~= nil then 1 else 0) else w.v or 0 end, rand = function() return 0.5 end, pick = function(t) return t[1] end }, { __index = function() return function() end end })
    require("vcpdfr/missions/scene")(M)
    w.goal.p = "me" -- il suivait l'agent
    V.request_van("p", function() w.booked += 1 end)
    local u = V.services[1].units.van
    u.phase, u.t, u.car, u.ped, u.x, u.y, u.z = "drive", 0, "van", "cop", 0, 20, 0
    w.u = u
    function w.run(s)
        for n = 1, math.ceil(s / 0.1 - 0.001) do
            if n % 20 == 0 then T.wait(16) end -- VISE compte les pas de chaque appel
            w.v = 0
            if u.phase == "drive" and w.drive ~= nil and not w.jam then
                local gap = math.sqrt((w.drive[1] - w.at.van[1]) ^ 2 + (w.drive[2] - w.at.van[2]) ^ 2)
                if gap > 4 then
                    w.v = 12
                    w.at.van[1] += (w.drive[1] - w.at.van[1]) / gap * 1.2
                    w.at.van[2] += (w.drive[2] - w.at.van[2]) / gap * 1.2
                end
            end
            for h, to in w.goal do
                if w.walkers[h] and w.at[h] ~= nil and w.inside[h] == nil and w.at[to] ~= nil then
                    local gap = away(h, to)
                    if gap > 1.2 then
                        w.at[h][1] += (w.at[to][1] - w.at[h][1]) / gap * 0.15
                        w.at[h][2] += (w.at[to][2] - w.at[h][2]) / gap * 0.15
                    end
                end
            end
            V.update_services("me", 0.1)
        end
    end
    return w, V, C
end

T.test("transport: le detenu attend, le fourgon s'arrete sur la route et l'emmene", function()
    local w, V = world()
    w.run(1)
    T.equal({ w.goal.p, w.drive[1], w.drive[2] }, { nil, 0, 0 } :: any, "il ne suit plus l'agent, la route a cote de lui est le but")
    w.run(70)
    T.equal({ w.booked, w.left[1], w.left[2], w.left[3], w.left[4], w.inside.p, w.inside.cop, #V.services }, { 1, "van", "cop", "p", 1, "van", "van", 0 } :: any)
end)

T.test("transport: un fourgon sans siege arriere le prend devant", function()
    local w = world()
    w.seats, w.max = {}, 1
    w.run(90)
    T.equal({ w.booked, w.left[3], w.left[4], w.seat }, { 1, "p", 0, 0 } :: any)
end)

T.test("transport: bloque en vue, l'agent finit a pied ; bloque trop loin, il est pose a cote", function()
    local w, _, C = world()
    w.jam, w.at.van = true, { 0, 60 }
    w.run(C.VAN_STILL_S + 1)
    T.equal({ w.u.phase, w.jump }, { "work", nil } :: any)
    w.run(140)
    T.equal(w.booked, 1)
    w = world()
    w.jam, w.at.van = true, { 0, 200 }
    w.run(C.VAN_LATE_S - 1)
    T.equal(w.u.phase, "drive")
    w.run(2)
    T.equal({ w.u.phase, w.jump[1], w.jump[2] }, { "work", 0, 20 } :: any)
    w.run(80)
    T.equal(w.booked, 1)
end)

T.test("transport: personne ne bouge ni ne monte seul, il part quand meme avec le detenu", function()
    local w = world()
    w.walkers, w.no_enter = {}, true
    w.run(170)
    T.equal({ w.booked, w.left[3], w.inside.p, w.inside.cop }, { 1, "p", "van", "van" } :: any)
    w = world()
    w.walkers, w.no_enter, w.seats, w.cab = {}, true, {}, false
    w.run(170)
    T.equal({ w.booked, w.gone[1], w.left[2], w.left[3] }, { 1, "p", "cop", nil } :: any, "aucun siege : il disparait avec le fourgon")
end)

T.test("transport: il attend la fin des menottes", function()
    local w = world()
    w.cuffing = true
    w.run(12)
    T.equal({ w.u.phase, w.u.step, w.goal.p, w.inside.cop }, { "work", nil, "me", "van" } :: any)
    w.cuffing = false
    w.run(80)
    T.equal(w.booked, 1)
end)

T.test("transport: l'agent le tient par le bras jusqu'au fourgon, puis le lache pour monter", function()
    local w, V = world()
    local held, order = false, {}
    V.escort_start = function(leader, person) held = true; table.insert(order, leader .. " tient " .. person) end
    V.escort_stop = function() if held then table.insert(order, "lache " .. tostring(w.inside.p)) end held = false end
    V.escort_holds = function() if held then w.goal.p = nil; w.at.p = { w.at.cop[1] + 0.6, w.at.cop[2] } end return held end
    w.run(90)
    T.equal({ order[1], order[2], #order, w.booked, w.left[3] }, { "cop tient p", "lache nil", 2, 1, "p" } :: any)
end)
