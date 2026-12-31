-- Pour tests/plugins-integration.test.luau : attendre dans le vrai VISE, avec et sans pcall.
local SDK = require("vcpdfr/sdk")
local Main = SDK.Plugin({ Name = "Attente", Version = "2.0" })
function Main:Initialize()
    SDK.GameFiber.Sleep(200)
    SDK.Game.LogTrivial("apres 200 ms")
    SDK.GameFiber.StartNew(function()
        local ok = pcall(SDK.GameFiber.Sleep, 100)
        SDK.Game.LogTrivial("fibre " .. tostring(ok))
    end)
    SDK.Functions.OnOnDutyStateChanged:Add(function(on) SDK.Game.LogTrivial("service " .. tostring(on)) end)
end
return Main
