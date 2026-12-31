-- Example for the VCPDFR API: two calls at the harbor and a counter for arrests.
-- Copy this file into the scripts folder of your build, next to vcpdfr.luau. Described in docs/API.md.

local CALLS = {
    ["harbor.theft"] = {
        title = "Theft at the harbor",
        brief = "A man is carrying boxes out of a warehouse.",
        on_foot = true, crime = "theft", places = { "shop", "auto" }, weight = 1.5,
        carry_item = { text = "a crate of new phones", arrest = true, theft = true, chance = 0.8 },
        twists = { { chance = 0.3, after = 15, text = "The caller adds: he is not alone." } },
    },
    ["harbor.smugglers"] = {
        title = "Armed smugglers",
        brief = "Shots were heard during a handover near the docks.",
        places = { "auto", "gas" }, require_place = true, shootout = { 3, 0 },
        weapons = { "pistol", "smg", "shotgun" }, night = 2, weight = 0.8,
    },
}

local waiting, arrests = true, 0

vise.events.on("vcpdfr.ready", function() -- after every start of VCPDFR: it has forgotten our calls
    waiting = true
end)

vise.events.on("vcpdfr.arrest", function(p)
    arrests += 1
    vise.log("harbor: arrest " .. arrests .. ": " .. tostring(p.name))
end)

vise.on_tick(function()
    if waiting and vise.exports.has("vcpdfr.register_callout") then
        waiting = false
        for id, call in CALLS do
            local ok, why = vise.exports.call("vcpdfr.register_callout", id, call)
            if not ok then vise.log("harbor: " .. id .. ": " .. tostring(why)) end
        end
        vise.exports.call("vcpdfr.notify", "HARBOR", "Two new calls are available.", 5)
    end
    vise.wait(1000)
end)
