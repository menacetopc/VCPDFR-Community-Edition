-- Pour tests/plugins-integration.test.luau : une erreur ne doit rien arreter d'autre.
local SDK = require("vcpdfr/sdk")
local Main = SDK.Plugin({ Name = "Panne" })
function Main:Initialize()
    SDK.GameFiber.Sleep(50)
    error("panne voulue")
end
return Main
