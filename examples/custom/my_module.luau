-- Example for a module of your own. Copy it to scripts/lib/vcpdfr_custom/ and add "my_module" to `modules` in settings.luau.
-- Described in docs/CUSTOMIZE.md.
return function(kit)
    local V = kit.V

    -- a row on the radio page "Extensions"
    kit.add_action({
        title = "Coffee break", text = "Ten minutes without calls.",
        action = function()
            V.radio_hold_dispatch = true
            kit.hint("DISPATCH", "Enjoy your coffee.", 5)
            return "Dispatch leaves you alone."
        end,
    })

    -- hear about something, or change it
    kit.after("frisk", function(_, record)
        kit.log("searched " .. tostring(record.name))
    end)

    -- a call of your own, the same fields as in docs/API.md
    kit.add_callout("cafe.brawl", {
        title = "Trouble at the cafe", brief = "Two guests are shouting at each other.",
        on_foot = true, crime = "disturbance", places = { "bar", "shop" },
    })
end
