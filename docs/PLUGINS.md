# Messages between scripts and plugins

All messages are events on the VISE event bus: `vise.events.emit(name, payload)` and `vise.events.on(name, handler)`. This page is for work on VCPDFR itself. Other mods use [API.md](API.md); the messages here can change at any time.

Who sends and hears each event is listed in [reference/EVENTS.md](reference/EVENTS.md).

**Entities** are written as 32 hexadecimal digits (`V.hex(handle)`), `-` stands for none. Texts are separated by spaces unless noted.

## Is a plugin there?

| Event | Payload | Meaning |
| --- | --- | --- |
| `vcpdfr.core.ping` | - | asks all three plugins |
| `vcpdfr.core.pong` | names of the ready modules, such as `"backup group locker"` | a module is missing here when a game function was not found |
| `vcpdfr.core.screen` | size of the game window | sent with the pong |
| `vcpdfr.gear.pong` | `{ version, game }` | `game` is false on another version of the game |
| `vcpdfr.ui.pong` | `"ok"` | the window can be seen |

## vcpdfr_gear

Payloads are tables. Each request has a number `seq`; the answer carries the same.

| Request | Fields | Answer | Fields |
| --- | --- | --- | --- |
| `vcpdfr.gear.uniform` | `own`, `dst`, `src` (outfit collections), `pieces` | `vcpdfr.gear.uniform.done` | `ok`, `in`, `refused`, `out` (items), `ms` |
| `vcpdfr.gear.acquire` | `ped`, `item` (8 hex digits), `ammo` | `vcpdfr.gear.acquire.done` | `ok`: the game took the request. The weapon follows a moment later |
| `vcpdfr.gear.weapon` | `ped` | `vcpdfr.gear.weapon.done` | `fitted`, `total` (8) |
| `vcpdfr.gear.weapon.cancel` | - | none | |

- **uniform:** `dst` is a copy of the player's outfit and gets changed, `own` says which items are body, `src` is an officer's outfit. `pieces` replaces single parts: `collection:slot,slot;collection:slot`, collection 0 means wear nothing there. A new request ends the one before with `ok = false`.
- **acquire:** at most eight wait at the same time, one is handled per tick.
- **weapon:** the eight SWAT parts for a carried Duke 556. A new request ends the one before.

## vcpdfr_core

Texts. One module per file in `plugins-source/vcpdfr_core/src/`.

| Event | Payload | Meaning |
| --- | --- | --- |
| `vcpdfr.core.backup.step` | task, phase, entities, flags, distances | one step for one unit. The fields are in `backup.rs` (`Step`) |
| `vcpdfr.core.backup.report` | task, new phase | answer, only when the phase changes |
| `vcpdfr.core.backup.off` | group | a kind of driving order failed and stays off |
| `vcpdfr.core.backup.drop` / `.reset` | task / - | forget one unit / all |
| `vcpdfr.core.group.check` | ped, player, group, confirm, held, board, seconds since joining, report | watches an officer who walks and rides with the player |
| `vcpdfr.core.group.out` | reason | the officer has left the group |
| `vcpdfr.core.group.reset` | - | forget |
| `vcpdfr.core.locker.clear` | ped, reason | takes all weapons |
| `vcpdfr.core.locker.kit` | job, ped, armour 0/1, heal 0/1, ammo `key:count,...` | answers `.healed` (job, health, maximum), later `.armour` (maximum). Job 0 = no answer |
| `vcpdfr.core.locker.repair` / `.fuel` | vehicle | repair, fill up |
| `vcpdfr.core.mdt.start` | port | starts the [police computer](MDT.md), answers `.up` (port, address, pin) and `.watched` (on) |
| `vcpdfr.core.mdt.put` | op, into, id, value | one fact for its files, see `mdt/db.rs` |
| `vcpdfr.core.mdt.photo` | id | a picture of the game window |
| `vcpdfr.core.mdt.open` | - | opens the page in the browser |
| `vcpdfr.core.mdt.do` | n, id, value, page | answer: an order from the page |
| `vcpdfr.core.locker.bring` | job, vehicle, player | puts the car 8 m behind the player, answers `.brought` (job, 0/1) |
| `vcpdfr.core.locker.pump` | player | answers `.pumped` (0/1): is a pump near |
| `vcpdfr.core.plugins.list` | - | answers `.found`: the folders of the [plugins](PLUGIN-SDK.md) |
| `vcpdfr.core.shop.dress` | job, car, parts per tick, orders | `a:ITEM` add, `r:ITEM` remove, `f:SLOT:ITEM` fit. Answers `.done` (job) |
| `vcpdfr.core.shop.cancel` | job | stop |
| `vcpdfr.core.tp` | entity, x, y, z, milliseconds to hold still | jump |
| `vcpdfr.core.tp.cancel` | - | let go |
| `vcpdfr.core.voice.play` | path below `scripts/` | plays an Opus file, answers `.failed` (path) when it cannot |
| `vcpdfr.core.yield.step` | time, step, `lights` / `stop` / `-`, player, source, `vehicle:driver ...` | traffic makes room |
| `vcpdfr.core.yield.release` | `reason\|vehicle:driver ...` | let cars drive on |
| `vcpdfr.core.yield.state` | vehicles | answer: the cars being held |
| `vcpdfr.core.gate`, `vcpdfr.core.gate.toggle` | - | tools for finding gates, not used in normal play |

## vcpdfr_ui

| Event | Payload | Meaning |
| --- | --- | --- |
| `vcpdfr.ui.frame` | drawing commands, separated by `~`, at most 4096 characters | an empty text hides the window. Half a second of silence does too |
| `vcpdfr.ui.hidden` | `"ok"` | nothing can be seen, for example in exclusive full screen. The game draws the menus |
| `vcpdfr.ui.gone` | - | drawing has stopped for good |

Commands, fields separated by `|`, colors as `r,g,b,opacity`:

- `R|x|y|w|h|radius|color` rectangle
- `T|x|y|height|font|align|wrap|gap|max width|color|text` text
- `I|x|y|w|h|color|path` picture below `scripts/`
