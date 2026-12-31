-- A callout: somebody drives off with a stolen delivery van and runs when the officer comes near.
local SDK = require("vcpdfr/sdk")
local Functions, World, Game, GameFiber = SDK.Functions, SDK.World, SDK.Game, SDK.GameFiber

local StolenDelivery = SDK.Callout({ Name = "Stolen Delivery Van", Probability = SDK.CalloutProbability.Medium })

function StolenDelivery:OnBeforeCalloutDisplayed()
    local player = Game.LocalPlayer.Character
    local spot, heading = World.GetNextPositionOnStreet(player.Position:Around(450))
    if spot == nil then return false end

    self.Van = World.CreateVehicle(nil, spot, heading)
    self.Driver = World.CreatePed(nil, spot:Around(3), heading)
    if self.Van == nil or self.Driver == nil then return false end
    self.Driver:WarpIntoVehicle(self.Van, -1)
    self.Driver.BlockPermanentEvents = true

    Functions.SetPersonaForPed(self.Driver, { FullName = "Hank Morrow", Wanted = true, WantedInformation = "Theft" })
    Functions.SetVehicleStolen(self.Van, true)
    self.Van:SetContraband("a crate of new phones", true)

    self:ShowCalloutAreaBlipBeforeAccepting(spot, 60)
    self:AddMinimumDistanceCheck(100, spot)
    self.CalloutMessage = "A delivery van was taken while the driver was in a shop."
    self.CalloutPosition = spot
    Functions.PlayScannerAudioUsingPosition("kind_stolen", spot)
    return true
end

function StolenDelivery:OnCalloutAccepted()
    self.CalloutAdvisory = "Find the van"
    self.Blip = self.Van:AttachBlip()
    self.Blip:EnableRoute()
    self.Driver.Tasks:CruiseWithVehicle(self.Van, 13)
    return true
end

function StolenDelivery:Process()
    if self.Pursuit == nil then
        if not self.Driver.IsAlive or not self.Van:Exists() then
            self:End()
        elseif Game.LocalPlayer.Character:DistanceTo(self.Van) < 40 then
            GameFiber.Sleep(1500) -- they need a moment to notice the police
            self.Blip:Delete()
            self.CalloutAdvisory = "Stop the van"
            self.Pursuit = Functions.CreatePursuit()
            Functions.AddPedToPursuit(self.Pursuit, self.Driver)
            if not Functions.SetPursuitIsActiveForPlayer(self.Pursuit, true) then
                self:End()
            end
        end
    elseif not Functions.IsPursuitStillRunning(self.Pursuit) then
        Functions.AddExperience(40, "the van is back")
        self:End()
    end
end

function StolenDelivery:OnCalloutNotAccepted()
    -- what the callout made is removed by itself; here you could tell somebody
end

function StolenDelivery:End()
    Functions.PlayScannerAudio("code4")
end

return StolenDelivery
