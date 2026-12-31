-- VCPDFR: what a plugin builds on. Laid out like the API of LSPD First Response, so that whoever wrote callouts for LSPDFR
-- finds the same names here: Plugin, Callout, Functions, Events, GameFiber, World, Game, Ped, Vehicle, Blip, Vector3.
-- Own code, nothing of LSPDFR is in it. Described in docs/PLUGIN-SDK.md with a complete example in examples/plugins/.
--
--   local SDK = require("vcpdfr/sdk")
--
-- This file holds the shapes only; technique/plugins.luau fills in what they do. A plugin runs inside VCPDFR, not beside it.
local SDK: any = { Version = "1.0" }

-- ---------------------------------------------------------------------------
-- Words
-- ---------------------------------------------------------------------------
SDK.CalloutProbability = { Never = 0, VeryLow = 0.25, Low = 0.5, Medium = 1, High = 2, VeryHigh = 4 }
SDK.CalloutAcceptanceState = { Pending = "Pending", Running = "Running", Ended = "Ended" }
SDK.EBackupResponseType = { Code2 = "Code2", Code3 = "Code3", Pursuit = "Pursuit", SuspectTransporter = "SuspectTransporter" }
SDK.EBackupUnitType = { LocalUnit = "LocalUnit", SwatTeam = "SwatTeam", AirUnit = "AirUnit", Ambulance = "Ambulance", TowTruck = "TowTruck", PrisonerTransport = "PrisonerTransport" }
SDK.ELicenseState = { Valid = "Valid", Expired = "Expired", Suspended = "Suspended", Unlicensed = "None" }
SDK.EWorldPlace = { GasStation = "gas", Shop = "shop", Bank = "bank", Bar = "bar", Garage = "auto", Gym = "gym" }

-- ---------------------------------------------------------------------------
-- Vector3
-- ---------------------------------------------------------------------------
local Vector: any = {}
Vector.__index = Vector
local function vector(x: any, y: any, z: any): any
    return setmetatable({ X = tonumber(x) or 0, Y = tonumber(y) or 0, Z = tonumber(z) or 0 }, Vector)
end
Vector.__add = function(a, b) return vector(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
Vector.__sub = function(a, b) return vector(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
Vector.__mul = function(a, n) return vector(a.X * n, a.Y * n, a.Z * n) end
Vector.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
Vector.__tostring = function(a) return string.format("%.1f, %.1f, %.1f", a.X, a.Y, a.Z) end
function Vector:Length(): number return math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2) end
-- `other`: a Vector3, a Ped or a Vehicle
function Vector:DistanceTo(other: any): number
    local at = if other.X ~= nil then other else other.Position
    return if at == nil then math.huge else (self - at):Length()
end
function Vector:DistanceTo2D(other: any): number
    local at = if other.X ~= nil then other else other.Position
    return if at == nil then math.huge else math.sqrt((self.X - at.X) ^ 2 + (self.Y - at.Y) ^ 2)
end
-- somewhere this far away, at the same height
function Vector:Around(distance: number): any
    local a = math.random() * math.pi * 2
    return vector(self.X + math.cos(a) * distance, self.Y + math.sin(a) * distance, self.Z)
end
SDK.Vector3 = vector

-- ---------------------------------------------------------------------------
-- Plugin: the entry point. A plugin returns one from plugin.luau.
--   local Main = SDK.Plugin({ Name = "My Callouts", Version = "1.0.0", Author = "you" })
--   function Main:Initialize() ... end     once, after VCPDFR has started
--   function Main:Finally() ... end        when the scripts stop
--   function Main:Process() ... end        optional: every tick, without waiting
-- ---------------------------------------------------------------------------
local PluginBase: any = {}
PluginBase.__index = PluginBase
function PluginBase:Initialize() end
function PluginBase:Finally() end
function SDK.Plugin(info: any): any
    if type(info) ~= "table" or type(info.Name) ~= "string" then error("SDK.Plugin needs a table with a Name", 2) end
    return setmetatable({ IsPlugin = true, Name = string.sub(info.Name, 1, 60), Version = tostring(info.Version or "1.0"), Author = tostring(info.Author or ""),
        MinimumVersion = info.MinimumVersion }, PluginBase)
end

-- ---------------------------------------------------------------------------
-- Callout: a class of your own for each kind of call.
--   local Alarm = SDK.Callout({ Name = "Bank Alarm", Probability = SDK.CalloutProbability.Medium })
-- ---------------------------------------------------------------------------
local CalloutBase: any = {}
CalloutBase.__index = CalloutBase
SDK.CalloutBase = CalloutBase
-- choose the place, make people and cars, set CalloutMessage and CalloutPosition. false: not now
function CalloutBase:OnBeforeCalloutDisplayed(): boolean return true end
function CalloutBase:OnCalloutDisplayed() end
-- the player took it. false: it ends at once
function CalloutBase:OnCalloutAccepted(): boolean return true end
-- another unit has it: remove what you made
function CalloutBase:OnCalloutNotAccepted() end
-- every tick until End
function CalloutBase:Process() end
function CalloutBase:End() end
function CalloutBase:ShowCalloutAreaBlipBeforeAccepting(position: any, _radius: number?) self.AreaBlipPosition = position end
-- the call is dropped when the player is nearer, or further, than this
function CalloutBase:AddMinimumDistanceCheck(distance: number, position: any) table.insert(self.Checks, { min = distance, at = position }) end
function CalloutBase:AddMaximumDistanceCheck(distance: number, position: any) table.insert(self.Checks, { max = distance, at = position }) end

function SDK.Callout(info: any): any
    if type(info) ~= "table" or type(info.Name) ~= "string" or #info.Name < 3 then error("SDK.Callout needs a table with a Name", 2) end
    local class: any = setmetatable({}, { __index = CalloutBase })
    class.__index = class
    class.Info = { Name = string.sub(info.Name, 1, 60), Probability = tonumber(info.Probability) or SDK.CalloutProbability.Medium, HighRisk = info.HighRisk == true }
    class.Base = CalloutBase
    return class
end

-- ---------------------------------------------------------------------------
-- Events: SDK.Events.OnPursuitStarted:Add(function(pursuit) ... end)
-- ---------------------------------------------------------------------------
local Event: any = {}
Event.__index = Event
function Event:Add(fn: any): any
    if type(fn) ~= "function" then error("an event needs a function", 2) end
    table.insert(self.list, { fn = fn, owner = SDK.Owner })
    return fn
end
function Event:Remove(fn: any)
    for i = #self.list, 1, -1 do
        if self.list[i].fn == fn then table.remove(self.list, i) end
    end
end
SDK.Events = {}
for _, name in { "OnOnDutyStateChanged", "OnCalloutDisplayed", "OnCalloutAccepted", "OnCalloutNotAccepted", "OnCalloutFinished",
    "OnPulloverStarted", "OnPulloverDriverStopped", "OnPulloverEnded", "OnPursuitStarted", "OnPursuitEnded",
    "OnPedArrested", "OnPedFrisked", "OnPedPresentedId", "OnEvidenceDelivered", "OnVerdict", "OnDepartmentChanged" } do
    SDK.Events[name] = setmetatable({ name = name, list = {} }, Event)
end

SDK.Functions, SDK.GameFiber, SDK.World, SDK.Game, SDK.Natives = {}, {}, {}, {}, {}
SDK.Functions.OnOnDutyStateChanged = SDK.Events.OnOnDutyStateChanged -- where LSPDFR has it

return SDK
