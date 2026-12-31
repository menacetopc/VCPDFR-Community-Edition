-- @sans-script-principal
-- Les appels de examples/harbor_calls.luau restent valables pour l'interface. Copie des donnees : un test ne lit pas de fichier.
local T = require("vise_test")
T.test("api: les appels de l'exemple sont acceptes", function()
    local C: any = { CALLOUTS = {}, SWAT_CALLOUTS = {}, NATIVE_WEAPONS = { pistol = {}, smg = {}, shotgun = {} } }
    require("vcpdfr/technique/api")({ C = C, V = { pay = 0, rep = 0 }, log = function() end, hint = function() end, on_duty = function() return false end,
        stop = function() end, offer = function() end, xp = function() return 0 end, rank = function() return "" end, prisoners = function() return {} end })
    for id, call in { ["harbor.theft"] = {
        title = "Theft at the harbor", brief = "A man is carrying boxes out of a warehouse.",
        on_foot = true, crime = "theft", places = { "shop", "auto" }, weight = 1.5,
        carry_item = { text = "a crate of new phones", arrest = true, theft = true, chance = 0.8 },
        twists = { { chance = 0.3, after = 15, text = "The caller adds: he is not alone." } },
    }, ["harbor.smugglers"] = {
        title = "Armed smugglers", brief = "Shots were heard during a handover near the docks.",
        places = { "auto", "gas" }, require_place = true, shootout = { 3, 0 },
        weapons = { "pistol", "smg", "shotgun" }, night = 2, weight = 0.8,
    } } do
        local ok, why = vise.exports.call("vcpdfr.register_callout", id, call)
        T.equal({ ok, why }, { true })
    end
end)
