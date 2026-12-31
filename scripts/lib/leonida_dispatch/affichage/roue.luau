-- Leonida Dispatch: beside the game's weapon wheel (LB or Tab held), what opens the police radio: its icon and the
-- buttons or the key, for the device used last (V.pad) and as chosen in Radio > Parametres. The game does not say that
-- its wheel is up, so the held button decides. Part of V.kit_hud; the main script calls the returned function once.
return function(M: any)
    local C: any, V: any = M.C, M.V

    C.WHEEL_HINT_X = 420 -- from the middle of the screen to the hint (the screen is 1080 high); larger = further right
    C.WHEEL_HINT_Y = 0 -- below the middle of the screen; negative = higher
    C.WHEEL_HINT_S = 0.12 -- a short tap shows nothing
    C.WHEEL_FADE_S = 0.12
    C.WHEEL_KEY = "TAB" -- the game's own key for the wheel; change it here if you changed it in the game

    local PLATE_W, PLATE_H, ICON, BUTTON = 106, 88, 48, 24
    local ROWS = { 7, 47 } -- the two small blades beside the plate: buttons, words
    local since: number? = nil

    local function held(): boolean
        local inp = vise.input
        -- Alt+Tab leaves the game, it does not open the wheel
        return inp.pad_is_down("LB") == true or (inp.is_down(C.WHEEL_KEY) == true and not inp.is_down("ALT"))
    end

    local function wanted(): boolean
        return M.show_hud() and held() and V.panel == nil and V.show == nil
            and V.bk == nil and not (V.radio_active ~= nil and V.radio_active()) and V.hud_kit ~= nil and V.hud_kit.ready()
    end

    function V.draw_wheel_hint()
        if not wanted() then
            since = nil
            return
        end
        local now = M.clock_s()
        since = since or now
        local shown = now - (since :: number) - C.WHEEL_HINT_S
        if shown < 0 then
            return
        end
        local kit, Draw = V.hud_kit, V.UI.draw
        local K = kit.slope
        local blade = if V.mil_on then "m_tag" else "tag"
        local prompt = { key = "radio", label = "" }
        local words = if M.offer() ~= nil and not V.mil_on then "Repondre par radio" else "Ouvrir la radio"
        local widths = {
            V.draw_prompt(prompt, 0, 0, BUTTON, true) + 26,
            kit.measure(words, 11.5, "body") + 38,
        }
        local total = PLATE_W + K * PLATE_H + 4 + math.max(widths[1], widths[2])
        local x = math.min(Draw.width() / 2 + C.WHEEL_HINT_X, Draw.width() - 40 - total)
        local y = Draw.height() / 2 - PLATE_H / 2 + C.WHEEL_HINT_Y

        Draw.set_alpha(math.min(1, shown / C.WHEEL_FADE_S))
        kit.piece("tile", x, y, if V.mil_on then kit.olive else kit.blue)
        kit.piece("gloss", x, y)
        kit.piece("i_radio", x + (PLATE_W + K * PLATE_H - ICON) / 2, y + (PLATE_H - ICON) / 2, kit.white, ICON, ICON)
        for i, row in ROWS do
            local left = x + PLATE_W + K * (PLATE_H - row - 34) + 4 -- along the slanted edge of the plate
            kit.stretch(blade, left, y + row, widths[i], 24, 24)
            if i == 1 then
                V.draw_prompt(prompt, left + 17, y + row + 5, BUTTON)
            else
                kit.write(words, left + 19, y + row + 11.5, 11.5, "body", kit.white)
            end
        end
        Draw.set_alpha(1)
    end
end
