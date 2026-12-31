-- Example of a plugin for VCPDFR. Copy the folder ExampleCallouts to scripts/lib/vcpdfr_plugins/ and start the game.
-- Every name used here is explained in docs/PLUGIN-SDK.md.
local SDK = require("vcpdfr/sdk")
local Functions, Events = SDK.Functions, SDK.Events

local StolenDelivery = require("vcpdfr_plugins/ExampleCallouts/stolen_delivery")

local Main = SDK.Plugin({ Name = "Example Callouts", Version = "1.0.0", Author = "VCPDFR", MinimumVersion = "1.0.0" })

function Main:Initialize()
    Functions.OnOnDutyStateChanged:Add(function(onDuty)
        if onDuty then
            Functions.RegisterCallout(StolenDelivery)
            SDK.Game.DisplayNotification("Example Callouts is ready.", "Plugin")
        end
    end)
    Events.OnVerdict:Add(function(case)
        SDK.Game.LogTrivial(case.Name .. ": " .. case.Result)
    end)
end

function Main:Finally()
    SDK.Game.LogTrivial("bye")
end

return Main
