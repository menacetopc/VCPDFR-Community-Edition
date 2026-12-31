-- @sans-script-principal
-- L'arrestation : les deux personnes partent de la position prevue par l'animation, sans se pousser ni se traverser.
-- Le petit monde ci-dessous fait comme le jeu : caps en radians, corps qui se repoussent, joueur qui pousse le stick.
local T = require("vise_test")

local ATT, VIC = 0x70DE28AD, 0x9BD7A810

local function world(o)
    o = o or {}
    local w: any = { t = 0, apart = false, blocked = false, plays = {}, max_overlap = 0, jump = 0, hints = 0, cuffs = 0 }
    w.p = { me = { 0, 0, 10, o.h or 0 }, ped = { o.x or 0, o.y or 1.2, o.z or 10, o.ph or 2 } } -- x, y, z, cap
    local C: any, V: any = {}, { ai_off = {}, talk_open = false }
    w.C, w.V = C, V
    local function gap()
        return math.sqrt((w.p.me[1] - w.p.ped[1]) ^ 2 + (w.p.me[2] - w.p.ped[2]) ^ 2)
    end
    w.gap = gap
    local function native(name, _sig, ...)
        local a = { ... }
        if name == "ENTITY::GET_ENTITY_HEADING" then return true, w.p[a[1]][4] % (2 * math.pi) end
        if name == "ENTITY::SET_ENTITY_HEADING" then w.p[a[1]][4] = a[2]; return true end
        if name == "ENTITY::SET_ENTITY_COORDS_NO_OFFSET" then
            local e = w.p[a[1]]
            w.jump = math.max(w.jump, math.sqrt((e[1] - a[2]) ^ 2 + (e[2] - a[3]) ^ 2))
            e[1], e[2], e[3] = a[2], a[3], a[4]
            return true
        end
        if name == "ENTITY::SET_ENTITY_NO_COLLISION_ENTITY" then w.apart = true; return true end
        if name == "PAD::DISABLE_CONTROL_ACTION" then w.blocked = true; return true end
        if name == "TASK::PLAY_ENTITY_SCRIPTED_ANIM" then
            local clip = buffer.readu32(a[2], 0x0C)
            local me, ped = w.p.me, w.p.ped
            local dx, dy, h = ped[1] - me[1], ped[2] - me[2], me[4]
            w.plays[clip] = { t = w.t, side = dx * math.cos(h) + dy * math.sin(h), ahead = -dx * math.sin(h) + dy * math.cos(h),
                turn = math.deg((ped[4] - h) % (2 * math.pi)) }
            return true
        end
        if name == "TASK::CLEAR_PED_TASKS_IMMEDIATELY" then w.plays[if a[1] == "me" then ATT else VIC] = nil; return true end
        if name == "ENTITY::IS_ENTITY_PLAYING_ANIM" then
            local p = w.plays[a[3]]
            return true, p ~= nil and w.t - p.t < 6.033 and not (o.cut and a[3] == ATT and w.t - p.t > o.cut)
        end
        if name == "ENTITY::GET_ENTITY_FORWARD_VECTOR" then return true, -math.sin(w.p.me[4]), math.cos(w.p.me[4]), 0 end
        if name == "PED::SET_ENABLE_HANDCUFFS" then w.cuffs += 1; return true end
        if name == "ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME" then return true, 0 end
        if name == "WEAPON::_GET_DEFAULT_UNARMED_WEAPON_HASH" then return true, 1 end
        if name == "WEAPON::IS_PED_ARMED" or name == "CAMERA::IS_AIM_CAM_ACTIVE" then return true, false end
        return true, true
    end
    V.ai = function(_group, name, sig, ...) return (native(name, sig, ...)) end
    require("leonida_dispatch/controles/command")({ C = C, V = V, log = function() end, hint = function() w.hints += 1 end,
        call = native, pos = function(h) local e = w.p[h]; return e[1], e[2], e[3] end,
        valid = function(h) return h ~= nil end, is_dead = function() return false end,
        vehicle_of = function() return nil end, dist_between = gap, rand = function() return 0 end,
        stop = function() return nil end })
    function w.run(seconds)
        for _ = 1, math.floor(seconds / 0.02 + 0.5) do
            w.apart, w.blocked = false, false
            w.t += 0.02
            V.update_cuffs("me", 0.02)
            local playing = w.plays[ATT] ~= nil and w.t - w.plays[ATT].t < 6.033
            if gap() < 0.6 and not playing then w.max_overlap += 0.02 end
            if gap() < 0.6 and not w.apart then w.p.ped[2] += 0.05; w.pushed = true end -- the capsules push
            if o.stick and not w.blocked then w.p.me[1] += 0.03 end -- the player walks on
        end
    end
    return w
end

local function on_layout(w)
    for _, clip in { ATT, VIC } do
        local p = w.plays[clip]
        T.truthy(p ~= nil, "les deux animations partent")
        T.truthy(math.abs(p.side + 0.163) < 0.04 and math.abs(p.ahead - 0.164) < 0.04,
            string.format("position prevue, ici %.2f / %.2f", p.side, p.ahead))
        T.truthy(math.abs(p.turn - 91.4) < 7, string.format("angle prevu, ici %.0f", p.turn))
    end
    T.equal(w.plays[ATT].t, w.plays[VIC].t)
end

T.test("arrestation: position et angle justes, quelle que soit la direction", function()
    for i = 0, 7 do
        local a = i * math.pi / 4
        local w = world({ h = a, x = -math.sin(a) * 1.2, y = math.cos(a) * 1.2, ph = i })
        w.V.cuff_ped("ped")
        w.run(2)
        on_layout(w)
        T.truthy(w.jump < 0.6, "personne n'est deplace loin")
    end
end)

T.test("arrestation: le joueur qui pousse le stick ne casse rien, les corps ne se repoussent pas", function()
    local w = world({ stick = true })
    w.V.cuff_ped("ped")
    w.run(3)
    on_layout(w)
    T.truthy(not w.pushed)
    T.truthy(w.max_overlap <= 0.1, "jamais debout l'un dans l'autre avant l'animation")
    w.run(5)
    T.truthy(not w.V.cuffs_busy("ped") and w.cuffs == 1)
    T.truthy(not w.pushed, "apres l'animation, pas de poussee tant que le joueur ne s'est pas ecarte")
    T.truthy(w.gap() > 0.7 and w.V.arrest_parting == nil)
end)

T.test("arrestation: trop loin, il faut s'approcher ; sans approche, menottes sans animation", function()
    local w = world({ y = 2.8 })
    w.V.cuff_ped("ped")
    w.run(5)
    T.truthy(w.hints == 1 and next(w.plays) == nil)
    w.p.me[2] = 1.5
    w.run(2)
    on_layout(w)
    w = world({ y = 2.8 })
    w.V.cuff_ped("ped")
    w.run(18)
    T.truthy(w.cuffs == 1 and next(w.plays) == nil and w.gap() > 2.7)
end)

T.test("arrestation: animation coupee ou marche entre les deux, personne ne reste dans l'autre", function()
    for _, o in { { cut = 1 }, { z = 10.6 } } do
        local w = world(o)
        w.V.cuff_ped("ped")
        w.run(4)
        T.truthy(w.cuffs == 1 and not w.V.cuffs_busy("ped"))
        T.truthy(w.gap() > 1.1, string.format("ecart %.2f", w.gap()))
    end
end)
