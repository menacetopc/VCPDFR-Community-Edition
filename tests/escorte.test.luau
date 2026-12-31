-- @sans-script-principal
-- La main sur le bras du detenu : attache a cote de l'agent, pas menottes au rythme de l'agent, lache devant un mur.
local T = require("vise_test")
local WALK, IDLE, RUN, PAIR = 0x7378D35E, 0xF672DE2B, 0xF9459591, 0xF89EC4E3

local function world()
    local w: any = { at = { me = { 0, 0 }, p = { 1, -1 }, far = { 9, 9 } }, plays = {}, on = {}, to = {}, stops = 0, v = 0, wall = false, dicts = true, inside = {}, sticks = true, head = { me = 0, p = 1 } }
    local C: any, V: any = {}, { ai = function(_, _, _, ped, b)
        local e = { ped = ped, dict = buffer.readu32(b, 8), clip = buffer.readu32(b, 12), phase = buffer.readf32(b, 16), speed = buffer.readf32(b, 20), filter = buffer.readu32(b, 28), flags = buffer.readu32(b, 56) }
        table.insert(w.plays, e)
        w.on[ped] = e.dict
        return true
    end }
    w.C, w.V, w.prisoners = C, V, { { ped = "far", stage = "cuffed", name = "Loin" }, { ped = "p", stage = "cuffed", name = "Bo" } }
    local function away(a, b) return math.sqrt((w.at[a][1] - w.at[b][1]) ^ 2 + (w.at[a][2] - w.at[b][2]) ^ 2) end
    require("vcpdfr/controles/escort")({ C = C, V = V, log = function(t) w.log = t end, valid = function(h) return w.at[h] ~= nil end, pos = function(h) return w.at[h][1], w.at[h][2], 0 end,
        dist_between = away, vehicle_of = function(h) return w.inside[h] end, is_dead = function(h) return w.dead == h end, speed = function() return w.v end, prisoners = function() return w.prisoners end,
        call = function(n, _, a, b, c, d, e)
            if n == "STREAMING::DOES_ANIM_DICT_EXIST" then return true, w.known ~= false end
            if n == "STREAMING::HAS_ANIM_DICT_LOADED" then return true, w.dicts end
            if n == "ENTITY::GET_ENTITY_HEADING" then return true, w.head[a] or 0 end
            if n == "ENTITY::HAS_ENTITY_CLEAR_LOS_TO_COORD" then return true, not w.wall or c < 0 end -- le mur est a droite : derriere, il y a de la place
            if n == "ENTITY::ATTACH_ENTITY_TO_ENTITY" then w.to[a] = { b, d, e } end
            if n == "ENTITY::DETACH_ENTITY" then w.to[a] = nil end
            if n == "ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY" then return true, w.sticks and w.to[a] ~= nil end
            if n == "ENTITY::IS_ENTITY_PLAYING_ANIM" then return true, w.on[a] == b end
            if n == "ENTITY::GET_ENTITY_ANIM_CURRENT_TIME" then return true, 0.4 end
            if n == "TASK::STOP_ANIM_TASK" then w.on[a] = nil; w.stops += 1 end
            if n == "WEAPON::IS_PED_ARMED" then return true, w.armed == true end
            if n == "ENTITY::SET_ENTITY_COORDS_NO_OFFSET" then w.behind = { b, c } end
            return true, false
        end })
    function w.run(s) for n = 1, math.ceil(s / 0.05 - 0.001) do if n % 20 == 0 then T.wait(16) end V.update_escorts(0.05) end end
    function w.last(ped) for i = #w.plays, 1, -1 do if w.plays[i].ped == ped then return w.plays[i] end end return nil end
    return w, V, C
end

T.test("escorte: la radio prend le bras du plus proche et le lache", function()
    local w, V, C = world()
    T.equal(V.toggle_escort("me"), "Vous tenez Bo par le bras.")
    w.run(1)
    T.truthy(V.escort_holds("p"))
    T.near(w.to.p[2], C.ESCORT_X, 0.001)
    T.near(w.to.p[3], C.ESCORT_Y, 0.001)
    local arm = w.last("me")
    T.equal({ arm.dict, arm.speed, arm.filter, arm.flags }, { PAIR, 0, 0x72BC0F25, 49 })
    T.near(arm.phase, C.ESCORT_PHASE, 0.001)
    T.equal({ w.last("p").dict, w.last("p").flags }, { IDLE, 1 })
    T.equal(V.toggle_escort("me"), "Vous lachez le bras du detenu.")
    T.equal({ w.to.p, w.on.me, w.on.p, V.escort_holds("p") }, { nil, nil, nil, false } :: any)
    w.prisoners = {}
    T.equal(V.toggle_escort("me"), "Aucun detenu menotte pres de vous.")
end)

T.test("escorte: les pas suivent l'agent, une arme libere le bras", function()
    local w, V = world()
    V.toggle_escort("me")
    w.run(1)
    w.v = 1.81
    w.run(1)
    T.equal(w.last("p").dict, WALK)
    T.near(w.last("p").speed, 1, 0.01)
    w.v = 2.4
    w.run(1)
    T.near(w.last("p").phase, 0.4, 0.001, "la foulee continue")
    w.v = 4.5
    w.run(1)
    T.equal(w.last("p").dict, RUN)
    w.armed = true
    w.run(1)
    T.equal({ w.on.me, V.escort_holds("p") }, { nil, true } :: any)
end)

T.test("escorte: un mur, il passe derriere, puis le bras est repris", function()
    local w, V = world()
    V.toggle_escort("me")
    w.run(1)
    w.wall = true
    w.run(0.2)
    T.equal(V.escort_holds("p"), false)
    T.near(w.behind[2], -0.8, 0.001)
    w.wall = false
    w.run(2)
    T.truthy(V.escort_holds("p"))
end)

T.test("escorte: voiture, mort, animations absentes ou refus du jeu : il est lache et suit", function()
    local w, V = world()
    V.toggle_escort("me")
    w.run(1)
    w.inside.me = "car"
    w.run(0.1)
    T.equal({ w.to.p, V.escorted_by("me") }, { nil, nil } :: any)
    w, V = world()
    w.sticks = false
    V.escort_start("me", "p")
    w.run(12)
    T.equal({ w.to.p, V.escorted_by("me") }, { nil, nil } :: any, "trois essais")
    w, V = world()
    w.known = false
    V.escort_start("me", "p")
    w.run(1)
    T.equal({ V.escorted_by("me"), #w.plays }, { nil, 0 } :: any)
    T.equal(V.toggle_escort("me"), "Impossible ici : le detenu vous suit.")
    w, V = world()
    V.escort_start("me", "p")
    w.run(1)
    V.escort_clear()
    T.equal(w.to.p, nil)
end)
