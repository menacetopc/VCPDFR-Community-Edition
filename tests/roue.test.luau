-- @sans-script-principal
-- Pres de la roue des armes : l'icone et les boutons de la radio, seulement avec LB ou Tab maintenu.
local T = require("vise_test")

-- comme locale.characters, sans charger toutes les langues ; VISE n'a pas la bibliotheque utf8
local function characters(text: string): { any }
    local out, i = {}, 1
    while i <= #text do
        local b = string.byte(text, i)
        local n = if b < 0x80 then 1 elseif b < 0xE0 then 2 else 3
        local code = if n == 1 then b elseif n == 2 then b - 0xC0 else b - 0xE0
        for j = 1, n - 1 do code = code * 64 + string.byte(text, i + j) - 0x80 end
        table.insert(out, { string.sub(text, i, i + n - 1), code, 1 })
        i += n
    end
    return out
end

local function fixture()
    local w: any = { clock = 10, lb = false, images = {}, icons = {}, hud = true }
    local Draw: any = { width = function() return w.width or 1920 end, height = function() return 1080 end,
        set_alpha = function(a) w.alpha = a end, backend = function() return "game" end,
        picture = function(path) return { key = path } end, count = function() return #w.images end,
        has_icon = function() return true end, button_size = function(_, h) return h, h end,
        cap_size = function(c) return c * 1.4 end, measure = function(t, s) return #t * s * 0.5 end,
        text = function(t, x, y) table.insert(w.icons, { t, x, y, 14, 14 }) end, round_rect = function() end,
        icon = function(n, x, y, wi, h) table.insert(w.icons, { n, x, y, wi, h }) end,
        image = function(_, x, y, wi, h, col, uv) table.insert(w.images, { x, y, wi, h, col, uv }) end }
    local C: any = { CONTROLS = { radio = { "F6", "LB + D-pad Down" } } }
    local locale = { text = function(t) return if t == "Ouvrir la radio" then "Funk öffnen" else t end,
        current = function() return "de" end,
        characters = characters }
    local V: any = { UI = { draw = Draw, text = Draw.text }, locale = locale, pad = true, cap = function(c) return c end }
    -- les touches de w.lb et w.keys, tenues pour de vrai ; un tick passe quand elles changent
    local down: { [string]: boolean } = { TAB = true, ALT = true, LB = true }
    local function buttons()
        local want = { LB = w.lb == true, TAB = w.keys ~= nil and w.keys.TAB == true, ALT = w.keys ~= nil and w.keys.ALT == true }
        local changed = false
        for key, on in want do
            if down[key] ~= on then
                changed = true
                if key == "LB" then (if on then T.pad_hold else T.pad_release)(key) else (if on then T.hold else T.release)(key) end
            end
        end
        down = want
        if changed then T.wait(0) end
    end
    buttons()
    local M = { C = C, V = V, log = function() end, toasts = {}, clock_s = function() return w.clock end,
        show_hud = function() return w.hud end, icon_draws = function() return {} end, stop = function() return nil end,
        offer = function() return w.offer end, offer_timer = function() return 0 end, valid = function() return true end,
        pos = function() return 0, 0, 0 end }
    require("vcpdfr/affichage/hud")(M)
    require("vcpdfr/affichage/hud_unit")(M)
    require("vcpdfr/affichage/roue")(M)
    function w.frame(dt)
        w.clock += dt or 0.05
        w.images, w.icons = {}, {}
        buttons()
        V.draw_wheel_hint()
        return #w.images + #w.icons
    end
    function w.hold(s) w.lb = true; for _ = 1, math.ceil(s / 0.05) do w.frame() end; return #w.images + #w.icons end
    return V, w, C
end

T.test("roue: LB maintenu montre l'icone et les boutons, un appui bref non", function()
    local V, w = fixture()
    T.equal(w.frame(), 0)
    T.equal(w.hold(0.1), 0)
    T.truthy(w.hold(0.5) > 5 and w.hold(0.5) < 40)
    T.equal({ w.icons[1][1], w.icons[2][1], w.icons[3][1] }, { "btn_lb", "+", "btn_dpad_down" })
    T.equal(w.alpha, 1)
    w.lb = false
    T.equal(w.frame(), 0)
end)

T.test("roue: les boutons suivent le raccourci choisi", function()
    local V, w, C = fixture()
    C.CONTROLS.radio[2] = "LB + R3"
    w.hold(0.5)
    T.equal(w.icons[3][1], "btn_r3")
end)

T.test("roue: au clavier, Tab montre la touche choisie, et le dernier appareil utilise decide", function()
    local V, w, C = fixture()
    V.pad, w.keys = false, { TAB = true }
    for _ = 1, 10 do w.frame() end
    T.equal(w.icons[1][1], "F6")
    C.CONTROLS.radio[1] = "Ctrl+F7"
    w.frame()
    T.equal(w.icons[1][1], "Ctrl+F7")
    V.pad, w.keys, w.lb = true, nil, true
    w.frame()
    T.equal(w.icons[1][1], "btn_lb")
    V.pad, w.lb, w.keys = false, false, { TAB = true, ALT = true }
    T.equal(w.frame(), 0)
end)

T.test("roue: rien si radio ouverte, menu ouvert ou HUD masque", function()
    for _, change in { function(V) V.radio_active = function() return true end end,
        function(V) V.panel = {} end, function(_, w) w.hud = false end } do
        local V, w = fixture()
        change(V, w)
        T.equal(w.hold(0.6), 0)
    end
end)

T.test("roue: a droite du milieu et jamais hors de l'ecran", function()
    for _, width in { 1440, 1728, 1920, 2560 } do
        local _, w = fixture()
        w.width = width
        w.hold(0.5)
        for _, i in w.images do
            T.truthy(i[1] > width / 2 + 250 and i[1] + i[3] < width, "ecran " .. width)
        end
    end
end)

T.test("roue: un appel en attente change le texte", function()
    local V, w = fixture()
    local seen
    V.hud_kit.write = function(t) seen = t; return 0 end
    w.hold(0.5)
    T.equal(seen, "Ouvrir la radio")
    w.offer = {}
    w.frame()
    T.equal(seen, "Repondre par radio")
end)
