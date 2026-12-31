-- @sans-script-principal
-- LB et la croix : l'un puis l'autre, ou ensemble a quelques images pres, la radio s'ouvre une seule fois.
local T = require("vise_test")

local function world()
    local w: any = { now = {}, before = {}, hits = 0 }
    vise = { input = { pad_is_down = function(b) return w.now[b] == true end, is_down = function() return false end,
        just_pressed = function() return false end, pad_just_pressed = function(b) return w.now[b] == true and not w.before[b] end },
        storage = { get = function() return nil end, set = function() end } }
    local C: any = { CONTROLS = { radio = { "F6", "" }, duty = { "", "" }, accept = { "", "" }, decline = { "", "" }, backup = { "", "" }, hud = { "", "" },
        mil_accept = { "", "D-pad Right" } } }
    local V: any = {}
    require("leonida_dispatch/commandes/controls")({ C = C, V = V, now_s = function() return 0 end })
    w.V, w.C = V, C
    function w.tick(n, lb, down) -- n ticks with these buttons held
        for _ = 1, n do
            w.now = { LB = lb, DPAD_DOWN = down }
            if V.radio_pad_hit(w.strict) then w.hits += 1 end
            V.radio_pad_tick(0.02)
            w.before = w.now
        end
    end
    return w
end

T.test("radio: LB puis croix, ensemble, ou croix juste avant", function()
    for _, first in { { true, false }, { true, true }, { false, true } } do
        local w = world()
        w.tick(5, false, false)
        w.tick(4, first[1], first[2])
        w.tick(20, true, true)
        T.equal(w.hits, 1)
    end
end)

T.test("radio: croix tenue depuis longtemps, croix seule, ou radio deja ouverte : rien", function()
    local w = world()
    w.tick(30, false, true)
    w.tick(10, true, true)
    T.equal(w.hits, 0)
    w = world()
    w.strict = true
    w.tick(3, false, true)
    w.tick(10, true, true)
    T.equal(w.hits, 0)
end)

T.test("radio: le raccourci choisi vaut aussi pour les appels, pas pour le pilote", function()
    local w = world()
    w.V.set_radio_pad("r3")
    T.equal({ w.C.CONTROLS.accept[2], w.C.CONTROLS.decline[2], w.C.CONTROLS.mil_accept[2] }, { "LB + R3", "LB + R3", "D-pad Right" })
end)
