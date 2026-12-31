# Architecture

VCPDFR has three layers. VISE is the ground it stands on: we use it as it is and never change it.

```text
GTA VI
  └─ VISE                      runs the scripts, reaches the functions of the game, carries events
       ├─ scripts/vcpdfr.luau  the conductor: loads every module, holds the state, one tick after the other
       │    └─ scripts/lib/vcpdfr/...   one module per topic
       ├─ plugins              three small programs for what a script cannot do
       │    ├─ vcpdfr_core     Rust  driving of backup units, traffic, locker room, partner, teleport, radio voice
       │    ├─ vcpdfr_gear     C++   uniform on the player's body, SWAT parts, inventory of Jason and Lucia
       │    └─ vcpdfr_ui       Rust  draws the menus in a window of its own
       └─ other mods           through the API (API.md)
```

The launcher (`installer/`) is a program of its own. It copies the files, installs VISE when needed and edits the settings in the save file.

## Rules

1. **Nothing talks through files.** Scripts and plugins exchange events. The save file is only for what must survive a restart.
2. **One question, one answer.** Every request to `vcpdfr_gear` carries a number and gets exactly one answer with it. Answers to old questions are ignored.
3. **The game is touched in the tick only.** Event handlers note what to do, the next tick does it. That holds for scripts and plugins.
4. **Without a plugin the mod goes on.** A missing plugin switches off its part and is reported in `vise.log` (`health:`).
5. **No program without its source.** The repository holds no compiled files. GitHub builds the plugins and the launcher from what you can read here.
6. **VISE first.** What VISE can do itself is not built again. Weapons and items are given by `VISE::_GIVE_ITEM_TO_PED`.
7. **The API stays stable.** Inside we may change anything. What stands in API.md keeps working within its version.

## Start and tick

VISE loads `vcpdfr.luau`. It creates `C` (settings) and `V` (state and functions) and hands both to each module: `require("vcpdfr/...")({ C = C, V = V, ... })`. A module adds its functions to `V`; the list is in [reference/MODULES.md](reference/MODULES.md).

The work is split over several `vise.on_tick` handlers, because VISE gives each one its own time budget: the main loop, the military service, saving, the garage, the API and drawing. An error in one does not stop the others.

## Headings

The game measures angles in **radians**: 0 looks north and grows against the clock. `GET_ENTITY_HEADING`, `SET_ENTITY_HEADING` and creating peds or cars all use them. Road points of the mod keep degrees, so they are converted right where the game is called. Mixing both up was the cause of the wrong arrests and of units standing sideways.

## The arrest

`controles/command.luau`. The game's paired animation expects both people in one fixed layout, 23 cm apart. The order matters:

1. The officer steps up to 1.8 m, the weapon goes away, controls that would cancel the animation are blocked.
2. Both are placed on the layout and turned. The collision between the two is off from here on.
3. One tick later the layout is read back. If it is off by more than 4 cm or 7 degrees, they are placed again, four times at most.
4. Both animations start in the same tick and are watched. If one stops, both people go back to where they stood.
5. Afterwards the collision stays off until the officer has stepped away.

## Searching

`controles/search.luau`, the objects in `controles/items.luau`. On duty and on foot the game's looting actions (`INPUT_LOOT` and its relatives) are switched off every tick. The game names its actions by the joaat hash of their name; `INPUT_ENTER` and `INPUT_CONTEXT` fit that rule. The actions that share Y are taken away only next to a body.

Four times a second the script looks for a body in reach; Y searches it. Living people and cars are searched from the radio only, and that works as it did in Leonida Dispatch: `controles/interactions.luau` decides when a search counts. The pictures only show it.

`V.show_finds` takes the finds and shows them one after the other in a menu at the bottom of the screen. Green is legal, red is illegal. The illegal ones come from the record of the person (`carry`, `contraband`); everyday objects only fill it up and stay the same when the search is repeated.

The pictures are drawn by `vcpdfr_ui`, or by the game when the plugin is missing. Beside the open radio there may be no room left for them in one frame; the text message is shown then.

## Settings and hooks

Every value of every script stands in the shared table `C`, every function other modules use in `V`. `technique/custom.luau` is loaded before anything else and uses that: a value of the player replaces the default in the moment a module sets it, and hooks wrap the functions of `V` once all modules are there. So a new script is customizable without doing anything for it, as long as it puts its values into `C` and its functions into `V`.

## Evidence

`controles/evidence.luau`. What is illegal in a search goes into the backpack the game itself gives the player for loot (`prop_am_con_bag_player_rucksack_01a`), worn on the back. Each piece keeps the name of the person. From the backpack it goes into the trunk of the patrol car and from there into the station, each time with the context button (`V.action_near`): one button, one thing at a time, chosen by where the officer stands.

Backpack, trunk and waiting cases are saved (`evidence`). When the game removes the car, the next patrol car has the evidence; only a burnt car loses it.

`carriere/prosecutor.luau` weighs a case when its evidence has arrived. The seriousness comes from the thing or the charge (`CASE_SEVERITY`), the pieces needed from `CASE_NEED` (never more than the case has to offer), the bonus from `CASE_BONUS`. The experience for the arrest itself waits in `case.pay`: without charges nobody gets it. Things that are lost prove nothing. Cases without evidence to hand in, such as a breath test or a warrant, go to court at once (`career.luau`).

While evidence is on its way, `V.evidence_due()` keeps dispatch from sending a new call. The player can give the case up with the key that ends a call.

`missions/crime_scene.luau` adds what a shooting leaves behind: the weapons of the suspects, cartridge cases where the officer fired, and a photo.

## Departments and careers

`carriere/departments.luau`. The department being played uses the saved values every module knows. A change puts them aside as `career_<id>` and brings back those of the other, then tells the modules that keep a copy. So a new value that belongs to a career only has to go into `KEYS` there, and into `take_over` when a module holds it in memory.

The order of writing protects the career: first the copy, then the mark `loading`, then the values. When the game stops in between, the next start finishes the change.

A uniform names its department (`dept` in `C.UNIFORMS`, `carriere/uniform.luau`), the first one of a department is its standard uniform. Models come from the ped list of the game; the short names in it are `vc` Vice City, `vb` Vice Beach, `vd` Vice-Dale, `kl` Key Lento, `ha` Hamlet, `pg` Port Gellhorn, `ab` Ambrosia, `bv` Belville, `ca` Capri, `ws` Waning Sands, `wb` Watson Bay, `lc` Leonard, `kc` Kelly, `mc` Mariana and `lx` Lummox County. A model hash is the MurmurHash3 of the name, so a name can be checked.

A patrol zone needs no borders: `V.zone_at` finds the nearest station. Dispatch leaves out places outside (`allowed` in `missions/dispatch_rotation.luau`). `tools/build-map.py` turns the same places into the map of the police computer.

## Database

`mdt/file.rs` in `vcpdfr_core`: SQLite, one table with a row for each entry, only what changed is written, in one transaction. `mdt/db.rs` holds the same in memory for the page. The script stays the owner of the careers and copies them one value at a time (`copy_next`), because a start of the mod cannot wait for a plugin. Only when the script has nothing saved does it ask the database (`vcpdfr.core.mdt.restore`).

## Plugins

`sdk.luau` holds the shapes, `technique/plugins.luau` the loader, fibers and the life of a callout, `technique/plugin_world.luau` what the functions do. The plugin `vcpdfr_core` lists the folders, because Luau in VISE cannot.

VISE has no `coroutine` library and allows eight tick routines for each script. Code that waits needs one of its own, so our own work shares five and three are kept: one for the callout under way, two for `GameFiber.StartNew`. A routine that VISE stops for calculating too long is noticed and named (`look_after_fibers`).

For dispatch a callout is an entry like any other with `prepare` and `accept`: `prepare` lets the plugin get ready, `V.offer_ready` puts it on offer, `V.callout` is the one under way.

## Police computer

`radio/mdt.luau` is loaded last and hears everything: it wraps functions such as `V.show_license`, `V.make_case` and `V.note`, and other modules report through `V.tell(what, ...)`. It sends one small event per fact, at most `MDT_SENDS` a tick, so no event comes near the limit of 4096 bytes. The plugin merges them and gives every change a number. The page asks once a second for what is newer.

Safety, tested in `mdt/server.rs`: only this PC by default, no host names (DNS rebinding), a header other web pages cannot send, a PIN for other devices with a lock after five wrong tries, plain file names, limits for size, time and connections. The page puts text in as text, never as HTML.

## Handcuffing somebody who is down

`controles/downed.luau`. "Down" is dead or knocked out: `IS_PED_DEAD_OR_DYING`, `IS_PED_INCAPACITATED`, `IS_PED_FATALLY_INJURED`, or `WAS_PED_KNOCKED_OUT` while limp. As the police does for its own safety, everybody is handcuffed. Nobody gets up.

1. A shootout lets go of the person (`V.release_actor`), or it would delete them at its end. The weapons are taken.
2. The game plays clips on the living only. So the dead are alive for the game from the tick on in which the clip `prone_arrest_v2` takes over, flat on the ground from its first pose. The body stays where it lies and keeps the direction of its head, the officer is placed beside it.
3. The hands are behind the back after 3 seconds, the officer is free after 6.3. After 9 the last pose is held for good: start phase 0.79 and speed 0 in the parameters of `PLAY_ENTITY_SCRIPTED_ANIM`. It is checked every second.
4. If the game refuses any of this, the body stays as it fell and counts as handcuffed all the same.

Clip, layout, timing and the held pose come from the measurements of Florinida FR.

The person is in `V.secured`, not among the prisoners, so the prisoner transport cannot take them. An ambulance called within 60 m comes for them (`missions/scene.luau`): the medic walks there, looks after them and takes them along, which books the arrest. Whoever leaves them behind loses reputation.

Whoever was seen fighting the officer gets `attacked` in the record, which justifies the arrest and is charged as assault. An arrest without a reason costs experience, as always.

## Weapons and items

`technique/native.luau` asks VISE. The game takes the request and hands the item over a few frames later, so the script looks until the weapon is there. VISE refuses while no script of the game runs yet; the request is then repeated for five seconds.

The game refuses some weapons for Jason and Lucia this way, the Taser for example. These go through `vcpdfr_gear` into the inventory, and after 2.5 seconds without success through VISE after all.

## Uniforms

An officer's clothes are put on a copy of the player's outfit, then the copy is worn. This way the head, hair and skin stay the player's own. `vcpdfr_gear` reads the clothing lists of the game in a second thread, because that takes about 0.2 seconds, and changes the copy in the tick.

## Calls

`missions/calls.luau` holds the 39 calls as plain data. `missions/dispatch_rotation.luau` picks the next one and avoids repeats. Calls of other mods are added to the same lists and cannot be told apart from there on.

## Where the plugins reach into the game

`vcpdfr_gear/src/game.cpp` and `vcpdfr_core/src/gate.rs` read memory of the game directly. Both check the exact game version first and do nothing on any other. After a game update these are the places to look at.

## History

Leonida Patrol by Zockernext became Leonida Dispatch by Fritix, which became VCPDFR. In version 1.0.0:

| Before | Now |
| --- | --- |
| `leonida_native.asi`, compiled, without its source | gone: VISE gives weapons and items, creates people |
| `leonida_fr_swat.asi`, commands through the save file, looked at ten times a second | `vcpdfr_gear`, events, every request answered |
| `leonida_rs.asi`, `leonida_ui.asi` | `vcpdfr_core`, `vcpdfr_ui` |
| compiled plugins in the repository | built by GitHub from source |
| no way in for other mods | API with calls, state and events |
