# API for other mods

Version 1.3. Your mod can add its own calls to VCPDFR, ask what the officer is doing, and hear about it. You need nothing but VISE: write a normal Luau script. A complete example is in [examples/harbor_calls.luau](../examples/harbor_calls.luau).

To write callouts and plugins that run inside VCPDFR, see [PLUGIN-SDK.md](PLUGIN-SDK.md). To change VCPDFR itself, see [CUSTOMIZE.md](CUSTOMIZE.md).

The first number of the version grows only when something old stops working.

## Is VCPDFR there?

Your script may load before VCPDFR, or the player may not have it. Always ask first, and call from `vise.on_tick`:

```luau
vise.on_tick(function()
    if vise.exports.has("vcpdfr.version") then
        vise.log("VCPDFR API " .. vise.exports.call("vcpdfr.version"))
    end
    vise.wait(5000)
end)
```

## Functions

Call them with `vise.exports.call(name, ...)`.

| Name | Arguments | Returns |
| --- | --- | --- |
| `vcpdfr.version` | - | version of this API as text, `"1.3"` |
| `vcpdfr.state` | - | table, see below |
| `vcpdfr.health` | - | table, see below |
| `vcpdfr.register_callout` | id, call | `true`, or `false` and the reason |
| `vcpdfr.remove_callout` | id | `true` when it was yours to remove |
| `vcpdfr.request_callout` | id | `true` when the call starts. Needs an officer on duty without a call |
| `vcpdfr.register_action` | id, title, text | `true`. Adds a row to the radio page "Extensions"; choosing it sends the event `vcpdfr.action` |
| `vcpdfr.setting` | name | a [setting](reference/SETTINGS.md): number, text or yes/no |
| `vcpdfr.career` | - | `{ name, department, department_name, rank, xp, money, reputation, figures }` |
| `vcpdfr.mdt` | - | `{ running, url, watched }`: the [police computer](MDT.md), its address, whether somebody has it open |
| `vcpdfr.mdt_message` | title, text | `true`. A line in the journal of the police computer, with a notice |
| `vcpdfr.notify` | title, text, seconds (2 to 15) | `false` when four messages are already waiting |

### `vcpdfr.state`

| Field | Values |
| --- | --- |
| `duty` | `"off"`, `"patrol"`, `"swat"`, `"military"` |
| `activity` | `"none"`, `"patrol"`, `"offer"`, `"responding"`, `"stop"`, `"pursuit"`, `"shootout"`, `"scene"`, `"callout"` (of a plugin) |
| `call`, `call_title` | the call on offer or under way, missing without one |
| `rank`, `xp`, `money`, `reputation` | the career |
| `prisoners` | how many are in custody |
| `department`, `department_name` | the department being played |

### `vcpdfr.health`

`version`, `api` and `vise` are version numbers, `callouts` and `foreign_callouts` count the calls. `core`, `gear` and `ui` say how each plugin is doing: `"ok"`, `"wait"` (the first 20 seconds), `"missing"` or, for `gear`, `"wrong game version"`. `plugins` counts the running [plugins](PLUGIN-SDK.md). The same line is written to `vise.log` once after the start, look for `health:`.

## Adding a call

```luau
local ok, why = vise.exports.call("vcpdfr.register_callout", "harbor.theft", {
    title = "Theft at the harbor",
    brief = "A man is carrying boxes out of a warehouse.",
    on_foot = true,
    crime = "theft",
    places = { "shop", "auto" },
    weight = 1.5,
    twists = { { chance = 0.3, after = 15, text = "The caller adds: he has a knife." } },
})
if not ok then vise.log(why) end
```

The call is offered by dispatch like any other, stands in the radio under the list of missions, and follows the same rules for arrests and experience.

- **The id** is `yourmod.name` in small letters, digits and `_`. Registering it again replaces the call.
- **Your table is copied.** Changing it later changes nothing; register again.
- **A mistake is refused**, with a reason you can read. Nothing is guessed or left out silently.
- **Up to 64 calls** from all other mods together.
- **After a reload** of VCPDFR your calls are gone. Listen to `vcpdfr.ready` and register them again.

| Field | Type | Meaning |
| --- | --- | --- |
| `title` | text, 3 to 60 | **required** |
| `brief` | text, 3 to 240 | **required**, what dispatch says |
| `weight` | number | how often compared to others, default 1 |
| `day`, `night` | number | multiplies `weight` by time of day, night is 21:00 to 5:00 |
| `places` | list | where: `gas`, `shop`, `bank`, `bar`, `auto`, `gym` |
| `require_place` | yes/no | only offer the call when such a place is in reach |
| `far` | yes/no | `false` = always close to the player |
| `flee` | 0 to 1 | chance that the driver does not simply obey |
| `moods` | table | exact chances `flee_early`, `flee_late`, `stall`, used instead of `flee` |
| `warrant`, `contraband` | 0 to 1 | what a check may turn up |
| `stolen`, `dui`, `violation` | yes/no | marks the driver's record |
| `record` | table | fixed entries, such as `{ license = "Suspended" }` |
| `start_pursuit` | yes/no | the chase starts as soon as the suspect is found |
| `on_foot` | yes/no | the suspect is a pedestrian |
| `crime` | text | with `on_foot`: `theft`, `drunk`, `disturbance`, `suspicious` |
| `drunk` | yes/no | with `on_foot` |
| `carry_item` | table | `{ text, arrest, theft, chance }`, what a search finds. The picture is chosen by words in `text` such as `pistol`, `knife`, `cocaine`, `pills`, `phones`, `bag`; otherwise an evidence bag is shown with your text |
| `arrest_chance` | 0 to 1 | chance that the act alone justifies an arrest |
| `scene` | text | `"accident"`: two crashed cars instead of a suspect |
| `shootout` | list | `{ suspects, second gang }`, up to 6 each. Needs `places` and `require_place` |
| `weapons` | list | for the suspects: `pistol`, `smg`, `shotgun`, `rifle`, `knife`, `baton`, `taser` |
| `high_risk` | yes/no | also offered on SWAT duty; shootouts always are |
| `twists` | list | `{ chance, after, text, record, mood }`, news on the way to the call |

## Events

Listen with `vise.events.on(name, function(p) ... end)`. The state is compared four times a second, so very short states can be skipped.

| Event | Fields | When |
| --- | --- | --- |
| `vcpdfr.ready` | as `vcpdfr.health` | once after each start, when the plugins have answered or time is up |
| `vcpdfr.duty` | `duty`, `before` | going on or off duty |
| `vcpdfr.call` | `activity`, `before`, `call`, `title` | the officer's activity or call changes |
| `vcpdfr.stop` | `stage`, `before`, `name` | a stop moves on; `stage` is `"over"` at the end |
| `vcpdfr.arrest` | `name`, `call` | somebody is put in handcuffs |
| `vcpdfr.search` | `name`, `items`, `result` | a search is finished. `items` are the names of the pictures, separated by spaces, `result` is `"legal"` or `"illegal"` |
| `vcpdfr.evidence` | `items`, `count` | evidence was handed in at the station |
| `vcpdfr.department` | `id`, `name`, `rank`, `xp` | the player changed the department, or reset or restored a career |
| `vcpdfr.mdt.report` | `id`, `type`, `title`, `case` | the player filed a report in the police computer |
| `vcpdfr.action` | `id` | the player chose your row in the radio |
| `vcpdfr.custody` | `prisoners`, `before` | a prisoner comes or goes |

`name` is the name on the papers of the person. Stages of a stop include `locate`, `halting`, `stopped`, `pursuit`, `foot_chase` and `armed_fight`.
