# Writing plugins

VCPDFR is a base for the work of others. Whoever has written callouts for LSPD First Response will feel at home: a plugin with `Initialize` and `Finally`, callouts as classes, `Functions`, `Events`, `GameFiber`, `World` and `Game`. The language is Luau instead of C#, and everything runs in GTA VI through VISE.

> The layout follows LSPDFR so that you can find your way. The code is our own, nothing of LSPDFR or RAGE Plugin Hook is in it, and there is no connection to their authors. Plugins made for LSPDFR do not run here, they have to be rewritten.

## Your first plugin

1. Copy the folder [examples/plugins/ExampleCallouts](../examples/plugins/ExampleCallouts) to `scripts/lib/vcpdfr_plugins/` in the game folder.
2. Start the game and go on duty. A message says that the plugin is ready.
3. Open the radio, "Dispatch and missions", "Choose a mission": your callout is in the list.

A plugin is a folder with a `plugin.luau`. VCPDFR finds it by itself, nobody has to enter it anywhere. Players install your plugin by copying the folder, updates do not touch it.

```text
scripts/lib/vcpdfr_plugins/
  MyCallouts/
    plugin.luau          the entry point
    bank_alarm.luau      as many files as you like
```

```luau
local SDK = require("vcpdfr/sdk")
local BankAlarm = require("vcpdfr_plugins/MyCallouts/bank_alarm")

local Main = SDK.Plugin({ Name = "My Callouts", Version = "1.0.0", Author = "you", MinimumVersion = "1.0.0" })

function Main:Initialize()
    SDK.Functions.OnOnDutyStateChanged:Add(function(onDuty)
        if onDuty then SDK.Functions.RegisterCallout(BankAlarm) end
    end)
end

return Main
```

Names of folders: letters, digits, `_` and `-`.

## A callout

```luau
local SDK = require("vcpdfr/sdk")
local BankAlarm = SDK.Callout({ Name = "Bank Alarm", Probability = SDK.CalloutProbability.Medium })

function BankAlarm:OnBeforeCalloutDisplayed()
    local spot, name = SDK.World.GetRandomPlace(SDK.EWorldPlace.Bank)
    if spot == nil then return false end
    self.CalloutMessage = "Silent alarm at " .. name .. "."
    self.CalloutPosition = spot
    self:ShowCalloutAreaBlipBeforeAccepting(spot, 50)
    return true
end

function BankAlarm:OnCalloutAccepted()
    self.CalloutAdvisory = "Drive to the bank"
    self.Blip = SDK.Blip(self.CalloutPosition)
    self.Blip:EnableRoute()
    return true
end

function BankAlarm:Process()
    if SDK.Game.LocalPlayer.Character:DistanceTo(self.CalloutPosition) < 15 then
        SDK.Game.DisplayNotification("False alarm. The manager says sorry.")
        SDK.Functions.AddExperience(25, "alarm checked")
        self:End()
    end
end

return BankAlarm
```

| Function | When it runs | Return |
| --- | --- | --- |
| `OnBeforeCalloutDisplayed` | dispatch picked your call. Choose the place, make people and cars | `false`: not now |
| `OnCalloutDisplayed` | the offer is on the screen | |
| `OnCalloutAccepted` | the player took it | `false`: ends at once |
| `OnCalloutNotAccepted` | declined, or nobody answered | |
| `Process` | every tick until the end | |
| `End` | once, at the end: through `self:End()`, the player, or the end of the shift | |

| Field | Meaning |
| --- | --- |
| `CalloutMessage` | what dispatch says |
| `CalloutPosition` | the place, for the distance and the direction on the HUD |
| `CalloutAdvisory` | what to do now. Shown on the HUD, change it as often as you like |
| `FriendlyName` | the title, otherwise the `Name` of the class |
| `State` | `Pending`, `Running` or `Ended` |

- `self:AddMinimumDistanceCheck(metres, position)` and `AddMaximumDistanceCheck` drop the call when the player is too near or too far.
- `Probability`: `Never` (only from the radio), `VeryLow`, `Low`, `Medium`, `High`, `VeryHigh`. `HighRisk = true` offers it on SWAT duty too.
- **You need not clean up.** People, cars and blips the callout made are given back at the end, except a prisoner or somebody in a traffic stop. Set `KeepAfterCallout = true` on a person or car to keep it yourself.

## Waiting

`GameFiber.Sleep(ms)`, `GameFiber.Yield()` and `GameFiber.WaitUntil(fn, ms)` work in the functions of a callout, except `End`, `OnCalloutDisplayed` and `OnCalloutNotAccepted`, in `Initialize`, and in whatever you start with `GameFiber.StartNew(fn)`. `World.CreatePed` and `World.CreateVehicle` wait as well. In an event or in `Main:Process()` they stop with a message.

VISE gives a script eight tick routines. Two are there for `GameFiber.StartNew`, for all plugins together, more wait in line. So **do not start a fiber that never ends**. For something every tick, write `function Main:Process()`.

## Functions

| Name | Does |
| --- | --- |
| `IsPlayerOnDuty()`, `GetPlayerRank()`, `GetPlayerExperience()` | the officer |
| `GetPlayerName()`, `GetCareer()` | Jason Duval, and his career: `department`, `department_name`, `rank`, `xp`, `money`, `reputation`, `figures` |
| `AddExperience(points, reason)` | up to 500 at a time, the pay follows |
| `GetVersion()`, `IsVersionAtLeast("1.2.0")` | the version of VCPDFR |
| `RegisterCallout(class)`, `UnregisterCallout(class)` | may be called again on every start of the shift |
| `StartCallout(name)`, `StopCurrentCallout()`, `IsCalloutRunning()`, `GetCurrentCallout()` | callouts of plugins |
| `CreatePursuit()`, `AddPedToPursuit(pursuit, ped)`, `SetPursuitIsActiveForPlayer(pursuit, true)` | starts a chase, by car or on foot. The first person drives or runs |
| `IsPursuitStillRunning(pursuit)`, `GetActivePursuit()`, `GetPursuitPeds(pursuit)`, `ForceEndPursuit(pursuit)` | |
| `IsPlayerPerformingPullover()`, `GetCurrentPullover()`, `GetPulloverSuspect(pullover)`, `ForceEndCurrentPullover()` | traffic stops |
| `GetPersonaForPed(ped)`, `SetPersonaForPed(ped, persona)` | `FullName`, `Age`, `Address`, `Wanted`, `WantedInformation`, `LicenseState`, `BloodAlcohol`. Reading also gives `Citations` and `VehicleStolen` |
| `GetVehicleOwnerName(car)`, `SetVehicleOwnerName(car, name)`, `SetVehicleStolen(car, true)` | what the plate check says |
| `IsPedArrested(ped)`, `IsPedACop(ped)` | |
| `RequestBackup(position, response, unit)` | `EBackupResponseType` and `EBackupUnitType`. The unit comes to the player |
| `PlayScannerAudio(clips)`, `PlayScannerAudioUsingPosition(clips, position)` | clips from `scripts/vcpdfr/voice`, separated by spaces |
| `SeizeEvidence(name, picture, ped)` | into the backpack, for the prosecution. `picture` is a name from `scripts/vcpdfr/items` |
| `AddMdtMessage(title, text)` | a notice in the [police computer](MDT.md) |

There is one stop or pursuit at a time.

## Events

`SDK.Events.<name>:Add(fn)` and `:Remove(fn)`.

| Event | Gets |
| --- | --- |
| `OnOnDutyStateChanged` | on duty: yes or no. Also as `Functions.OnOnDutyStateChanged` |
| `OnCalloutDisplayed`, `OnCalloutAccepted`, `OnCalloutNotAccepted`, `OnCalloutFinished` | the callout, those of plugins |
| `OnPulloverStarted`, `OnPulloverDriverStopped`, `OnPulloverEnded` | the pullover: `Suspect`, `Vehicle`, `OnFoot` |
| `OnPursuitStarted`, `OnPursuitEnded` | the pursuit |
| `OnPedArrested`, `OnPedFrisked`, `OnPedPresentedId` | person and persona. The person is `nil` when it is not the one of the current stop |
| `OnEvidenceDelivered` | how many pieces |
| `OnDepartmentChanged` | the career, as `GetCareer` |
| `OnVerdict` | `Name`, `Result` (`charged`, `part`, `dismissed`), `Charges` |

## World, people and cars

| Name | Does |
| --- | --- |
| `World.CreatePed(model, position, heading)` | a person, or `nil`. `model`: a name of the game, its hash, or `nil` for anybody |
| `World.CreateVehicle(model, position, heading)` | a car, or `nil` |
| `World.GetNextPositionOnStreet(position)` | the nearest road and its heading, or `nil` |
| `World.GetRandomPlace(kinds...)` | position and name of a shop, bank and so on, see `EWorldPlace` |
| `World.GetNearbyPeds()`, `World.GetNearbyVehicles()`, `World.GetHour()` | |
| `Vector3(x, y, z)` | `X`, `Y`, `Z`, `+`, `-`, `* number`, `:DistanceTo(other)`, `:DistanceTo2D(other)`, `:Around(metres)`, `:Length()` |

Both, `Ped` and `Vehicle`: `Position`, `Heading` (degrees), `Speed`, `Health`, `Model`, `ForwardVector`, `IsAlive`, `IsDead`, `IsInvincible`, `IsPositionFrozen`, `:Exists()`, `:Delete()`, `:Dismiss()`, `:DistanceTo(other)`, `:AttachBlip(color)`.

| Only `Ped` | Only `Vehicle` |
| --- | --- |
| `CurrentVehicle`, `IsInAnyVehicle`, `IsOnFoot`, `IsPlayer` | `Driver`, `LicensePlate`, `IsDriveable`, `IsSirenOn`, `IsPoliceVehicle` |
| `BlockPermanentEvents`, `KeepTasks` | `IsEngineOn`, `IsLocked` (write only) |
| `:WarpIntoVehicle(car, seat)`, `:GiveWeapon("pistol")` | `:SetContraband(text, illegal)` |
| `:SetCarriedItem(text, illegal)` | |
| `.Tasks:` `Clear`, `ReactAndFlee(from)`, `FightAgainst(target)`, `FollowEntity(target, metres)`, `StandStill(ms)`, `PutHandsUp(ms, facing)`, `EnterVehicle(car, seat)`, `LeaveVehicle()`, `CruiseWithVehicle(car, speed)` | |

`Game.LocalPlayer.Character`, `Game.DisplayNotification(text, title, seconds)`, `Game.DisplaySubtitle(text, ms)`, `Game.LogTrivial(text)`, `Game.IsKeyDown(key)` (pressed now), `Game.IsKeyDownRightNow(key)` (held), `Game.IsControllerButtonDown(button)`, `Game.Random(low, high)`.

`Blip(position, color)` has `:EnableRoute()`, `:Delete()` and `:Exists()`. Colors: `Yellow`, `Red`.

`Storage.Get(key, default)` and `Storage.Set(key, value)` save numbers, yes/no and short texts for your plugin. All of VCPDFR shares 64 KB, so keep it small.

`Natives.Call(name, signature, ...)` calls any function of the game: `true` and the results, or `false`. [reference/NATIVES.md](reference/NATIVES.md) lists the ones VCPDFR uses. There, headings are radians.

## When something goes wrong

- Every line in `vise.log` that starts with `plugin` names the plugin and the place.
- An error ends your callout and nothing else. A place that fails five times is switched off until the next start.
- Code that calculates for too long without waiting is stopped by VISE, and that tick routine is gone until the next start.
- Players can leave out a plugin without deleting it: `PLUGINS_OFF = { "MyCallouts" }` in [settings.luau](CUSTOMIZE.md).

## LSPDFR and VCPDFR

| LSPDFR | here |
| --- | --- |
| `plugins/LSPDFR/MyCallouts.dll` | `scripts/lib/vcpdfr_plugins/MyCallouts/plugin.luau` |
| `class Main : Plugin` | `SDK.Plugin({ Name = ... })` |
| `[CalloutInfo("Name", CalloutProbability.Medium)] class X : Callout` | `SDK.Callout({ Name = "Name", Probability = SDK.CalloutProbability.Medium })` |
| `base.OnCalloutAccepted()` | not needed |
| `Functions.OnOnDutyStateChanged += Handler` | `Functions.OnOnDutyStateChanged:Add(handler)` |
| `new Ped(model, position, heading)` | `World.CreatePed(model, position, heading)` |
| `new Vehicle(...)`, `new Blip(...)` | `World.CreateVehicle(...)`, `SDK.Blip(...)` |
| `ped.Tasks.Clear()` | `ped.Tasks:Clear()`, methods take a colon |
| `Settings.ini` | a `settings.luau` in your folder that returns a table |

Not there yet: several pursuits at once, animations, props, custom backup units, custom police stations.

## License

VCPDFR is under GPL-3.0. A plugin that uses the SDK runs as part of it, so publish yours under a license that fits, with its source.

Not tested in the game yet, see [TESTING.md](TESTING.md). For a mod of your own beside VCPDFR, use the [API](API.md).
