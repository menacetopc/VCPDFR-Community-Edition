<!-- Written by tools/build-reference.py. Change the code, then run it again. -->
# Modules

89 modules, 566 shared functions.

Every module gets the shared tables `C` (settings) and `V` (functions and state) from `vcpdfr.luau`. Listed are the functions it puts into `V`, so other modules can call them. The descriptions are the comments of the code, partly in French.

## `vcpdfr.luau`

VCPDFR Community Edition: play as a police officer in GTA VI (VISE Luau mod) Based on Leonida Dispatch by Fritix (GPL-3.0). Changes: README.md, CREDITS.md voice clips per character, 2026-12-17d (pursuit units patrol first) (scene map symbols)  Go on duty at your police station, take dispatch callouts, pull drivers over, check licenses, search cars, write citations, chase suspects who run, arrest them and drive them back to the station for booking. You earn XP and ranks.  Needs VISE 0.8.0 or newer on game build 1.0.2.1. Suspects and officers are spawned; a real driver from the traffic is the fallback. Only natives with verified 1.0.2.1 signatures are called.  This file wires the modules in lib/ together (C constants, V shared state, M what a module is given) and runs the tick. VISE refuses a script over 262144 bytes: a new system belongs in its own module, listed in mods.json.  Keyboard (hold Alt)          Controller (hold LB) F6     police radio          LB + D-pad Down Alt+P  go on / off duty      radio > Service Alt+B  open backup menu      radio > Renforts Alt+Y  accept a callout      by radio: hold LB, then D-pad Down Alt+R  pull over / stop      LB + D-pad Up Alt+X  end current callout   LB + D-pad Left Alt+T  call prisoner transport   RB + D-pad Right Z      hand on the holster       LB + D-pad Right A      emergency lights (AZERTY) L3 once in a car (or RB + D-pad Up) Shift+A next light pattern       G = the game's own siren key Alt+H  show / hide the HUD       (F4 menu; RB + D-pad Left opens it) At a stopped car or a suspect, walk up and use the game's interact button on the "PARLER" prompt. Everything is also in F4 -> Extensions & Custom Menus.

| Function | What it does |
| --- | --- |
| `load_icons(names: { string })` |  |
| `sweep_blips(same_session: boolean)` |  |
| `delete_entity(h: string): (boolean, any)` | Deletes a ped or car of ours: DELETE_VEHICLE / DELETE_PED, then DELETE_ENTITY, then _DELETE_ENTITY_DEFERRED (skips the owner check, the entity may go a moment later). The first two zero the handle buffer when they worked; after that the handle is never touched again. DELETE_ENTITY alone and the deferred one alone both left our shop cars standing (2026-12-12). |
| `offer_prompts(): (any, any)` | how to answer a call: on the controller by radio only (hold LB, the wheel shows the radio), on the keyboard its keys |
| `display_toast_title(title: string): string` | Keep the original toast title for grouping and menu routing. |
| `ai(group: string, name: string, sig: string, ...: any): boolean` |  |
| `keep_driver(drv: string, on: boolean)` | the driver ignores honking, crashes, being shot at: stays in the car |
| `flee_far(veh: string, drv: string, me: string): boolean` |  |
| `flee(veh: string, drv: string, me: string, try: number?, quiet: boolean?): boolean` |  |
| `update_drive_on(dt: number)` | every tick |
| `drive_on(veh: string, drv: string, watch: any?)` | hand a released driver back to normal traffic. The engine and brake are released first, the driver keeps the task, and V.update_drive_on checks that the car really rolls (cars used to stay parked after the stop). |
| `cuff(s: Stop)` | "Arrest": the person is cuffed where they stand and the stop stays open (user wish 2026-12-13): the car can still be searched, the person frisked and questioned. "Placer en garde a vue" (finish_with_arrest) then judges the arrest. |
| `arrest_to_transport(s: Stop)` | cuffed -> straight into the transport, without walking them to your car |
| `radio_clear()` | Jason clears the stop (10-98) |
| `warp_out(s: Stop)` | out of the car and stay out: the driver's old drive task (kept with SET_PED_KEEP_TASK) took them straight back in, so clear it and lock up The driver gets out through the door (TASK_LEAVE_ANY_VEHICLE "h,i32,i32->", research signature, group "leave": an error switches it off and the old warp is used). The doors are locked once the driver is out. |
| `order_out(s: Stop)` |  |
| `update_leaving(s: Stop, dt: number)` | every tick of a stop: waits for the driver to be out, then locks the doors (warp as the last resort) |
| `menu_next()` |  |
| `menu_next() V.vehicle_search_menu(s, open_talk_menu) end` |  |
| `menu_next()` |  |
| `call_allowed_on_duty(kind: any): boolean` |  |
| `kind_weight(k: any, night: boolean): number` | a call by weight (C.CALLOUTS[i].weight, default 1); `night` / `day` scale it by the game clock (CLOCK::GET_CLOCK_HOURS, verified "->i32"; night 21-5 h) |
| `pick_kind(me: string?): (any, any)` |  |
| `update_twist(s: Stop, dt: number)` | A call can change on the way (kind.twists: { chance, after, text, record, mood }): dispatch passes on a new report, the record or mood changes. One per call, while the suspect is being located, after `after` seconds (default 20). |
| `roll_mood(kind: any): string` |  |
| `shot_by_player(me: string, victim: string): boolean` |  |
| `use_of_force(me: string, stage_in: string, r: any)` |  |
| `fmt_dist(m: number): string` |  |
| `pick_call_place(me: string?, kinds: { string }?, allow_nearby: boolean?): any` |  |
| `place_dist(me: string, pl: any): number` |  |
| `set_route(x: number, y: number, z: number)` | GPS route on the minimap: a player waypoint at the call (HUD::_SET_NEW_WAYPOINT_AT_COORD, "f32,f32,f32,i32->" unpacked in 1.0.2.1, VISE cookbook / vise_helpers). Cleared on arrival or cancel (MAP::SET_WAYPOINT_OFF, verified) only while it is still ours: a waypoint the player set on their own since then stays. |
| `clear_route()` |  |
| `begin_respond(me: string, kind: any, place: any)` |  |
| `cancel_respond(why: string?)` |  |
| `update_respond(me: string, dt: number)` |  |
| `suspect_found(me: string, kind: any, veh: string, drv: string)` | a suspect car with its driver exists (found in the traffic or made by lib/vcpdfr/suspects/suspect.luau) |
| `hunt(me: string, kind: any, place: any?): boolean` | Where the suspect of a call comes from: dispatch makes its own (lib/vcpdfr/suspects/suspect.luau); the old search of the traffic / the people around is the fallback. true: a suspect or a search is under way. |
| `hunt_old(me: string, kind: any, place: any?): boolean` |  |
| `at_station(me: string): boolean` | the locker module: refuelling at a station too (false when no station is marked: near_station says true then) |
| `cheat_xp(n: number)` | The pages: lib/vcpdfr/affichage/menu.luau (built on the first ticks, not at load: every entry costs VM steps) |
| `cheat_pay(n: number)` |  |
| `key_backup(): boolean return V.bind_hit("backup") end` |  |
| `unload_prisoner(p: Prisoner)` | at the station: out of the car (warp; no verified leave-vehicle task), then the escort |
| `send_transport(p: Prisoner)` | a van drives up and takes them (lib/vcpdfr/missions/scene.luau); they wait where they stand |
| `run_test(me: string)` |  |
| `tick_body(dt: number)` |  |

## `affichage/hud.luau`

VCPDFR: patrol HUD, messages and screen markers (drawn by the UI kit). Part of vcpdfr.luau (moved out to stay under the script size limit). The main script calls the returned function once, at the place the code used to stand, with the helpers it needs.

| Function | What it does |
| --- | --- |
| `draw_chip(text: string, x: number, y: number, cap: number, bg: any, dot: boolean, dry: boolean?): number` | A filled label ("EN SERVICE", "PURSUIT", "DISPATCH"): the state is in the word, not only in the colour. Returns its width; dry = only measure. |
| `draw_prompt(p: any, x: number, y: number, hb: number, dry: boolean?): number` | A control hint: the game's own controller buttons (or the key on a white cap), then what it does. hb = button height. Returns its width; dry = only measure. |
| `draw_shade(mode: string, x: number, w: number, top: number, bottom: number, a: number)` | A dark band behind HUD text, so it reads over a bright sky. "right": solid from x, fading out to the right; "mid": fading out to both sides. Top and bottom fade out in steps (the kit has no 2-D soft edge that keeps its shape: the round "soft" shape left a dark blot beside the text, 2026-12-11). |
| `toast_active(): boolean` | a message is up (the toast uses up to ~60 of the ~360 sprites a frame the game allows) |
| `cap(n: number, face: string): number` |  |
| `put(text: string, x: number, y: number, n: number, face: string, color: any?, align: string?, max_w: number?)` | one line of text: face "condensed" (labels, headlines), "plain" or "bold"; y = top of the capitals |
| `money(n: number): string` |  |
| `card_box(x: number, y: number, w: number, h: number, top_h: number, top: any, body: any)` | a glass card: one rounded panel, a thin accent line under the head (teal; amber for a warning) |
| `put_star(x: number, y: number, size: number): number` | the police star in front of a title; returns the room it takes (0 while the game has not loaded the picture) |
| `draw_unit()` |  |
| `draw_radar_glass()` |  |
| `wrap_lines(t: any, text: string, size: number, room: number): { string }` | A message's text in lines. Wrapped once per message, word by word: measuring the growing line again for every word on every frame cost ~7300 of the 20000 steps a handler may use and stopped the whole mod (2026-12-12). |
| `draw_radio_toast(preferred: any?)` | Same card as the regular HUD. An interaction result must never wait behind radio chatter or an unrelated pending call while the radio is open. |
| `draw_toast()` |  |
| `draw_marker_label(text: string, x: number, y: number)` | Station and suspect labels in the game's font (the station picture itself stays on the overlay). The suspect gets a shape (down triangle), not only red. |
| `marker_scale(d: number): number` |  |
| `edge_point(yaw: number, dx: number, dy: number): (number, number)` | screen-edge point (fractions) towards a target that is not on screen. yaw = camera heading in radians, dx, dy = target minus camera. Behind the player = bottom edge. |
| `picture(path: string, x: number, y: number, w: number, h: number, c: any)` | our PNGs go through the game's renderer: the VISE overlay draws nothing with frame generation on |
| `draw_markers()` |  |
| `kit_hud(_dt: number)` |  |

## `affichage/hud_unit.luau`

VCPDFR: the patrol HUD, top right. Slanted blades under a light bar, drawn by the game itself from one picture (scripts/vcpdfr/hud/atlas.png, made by tools/build-hud.mjs): no overlay window, so nothing to pay in fluidity. light bar  flashes with your lights, counts an offered call down, fills with your XP plate      the ten-code of the situation blade      the call, what to do next, the distance and an arrow that points there, the steps of the call footer     unit, area, units with you, clock On a quiet patrol only the light bar and the footer stay (V.hud_discreet). When the picture cannot be loaded the plain card of hud.luau is drawn instead. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `hud_state(h: any, me: string)` | --------------------------------------------------------------------------- What the plate says. Called with the HUD text four times a second (update_hud) --------------------------------------------------------------------------- |
| `draw_unit()` |  |

## `affichage/intro.luau`

VCPDFR: the introduction for new players (2026-12-12). Five small tasks above the map that tick off while you play; nothing is blocked and nothing has to be closed. Starts by itself on a fresh save (no XP yet), F4 starts or stops it. Storage "intro_step": 1-5 = the task, 0 = done or stopped. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `update_intro(me: string, dt: number)` |  |
| `draw_intro()` | part of V.kit_hud: at the place of the short notices, which go first |

## `affichage/markers.luau`

What is marked on the screen: station icons, the suspect and call markers, the learned police cars, and what dispatch tells about the direction of a chase. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `own_model(model: string)` |  |
| `is_police_car(veh: string): boolean` | police car? (a learned police model, or its light bar is on right now) |
| `learn_car(veh: string)` |  |
| `edge_draw(x: number, y: number, z: number, d: number, name: string): any` | target not on screen and far away: a dot at the screen edge with the distance |
| `flee_brake(s: any, me: string, v: number, dt: number): boolean` |  |
| `pursuit_news(s: any, dt: number)` |  |

## `affichage/menu.luau`

VCPDFR: the F4 menu (Extensions & Custom Menus), rebuilt 2026-12-12. The mission picker is available alongside the duty and settings pages. The diagnostic pages are optional. The bridge knows no sub-pages: every page is one line in vise-menu's list. Nothing is built at load: one stage per tick, because every entry costs VM steps (20000 per handler and tick). Callbacks only set flags (menu_bridge swallows their errors); the work happens in the main tick. Part of vcpdfr.luau; the main script calls the returned function once.

| Function | What it does |
| --- | --- |
| `menu_build(): boolean` | Every tick. True while a stage was built: the main tick does nothing else then (step budget). |
| `menu_tick(dt: number)` | every tick once the pages exist: clicks in, changes out |

## `affichage/notifications.luau`

VCPDFR: the look of the messages. Same slanted blades, letters and picture as the patrol HUD (hud_unit.luau): a coloured end with an icon says what kind of message it is, a thin line at the bottom shows how long it stays. Only the drawing: which message is up, for how long and where stays in hud.luau, which draws its plain card whenever this one cannot (picture not loaded, letters missing, text too long). Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `notify_skin(t: any, a: number, kicker: string?, head: string, red: boolean, note: boolean): boolean` | true = drawn; false = hud.luau draws its plain card |

## `affichage/ownui.luau`

VCPDFR: menus drawn by our own renderer (plugins/vcpdfr_ui.asi, source plugins-source/vcpdfr_ui/). V.record(paint, ...) runs a panel's paint with a recording stand-in for the kit's Draw; V.ui_flush() sends what was recorded this tick. Without the plugin V.record just calls the paint, so the game draws as before. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `own_ui_ready(): boolean return own end` |  |
| `record(paint: any, ...: any)` |  |
| `record_beside(paint: any, ...: any): boolean` | as V.record, beside something recorded before. false: no plugin or no room left, nothing was drawn |
| `ui_flush(dt: number)` | once a tick, after the kit's tick |

## `affichage/reperes.luau`

VCPDFR: when a fixed place (station, garage, military base) shows on the maps. Part of vcpdfr.luau; the main script calls the returned function once. The game keeps a far marker stuck to the rim of the minimap: with every station and garage that made a crown of icons. So a place gets its marker when the player comes close, and all of them while the big map is up. The pause menu stops the game's frames, and VISE runs no script then: nothing can be added once it is open. So the far markers are made on the very tick its button goes down, and removed when the game runs again.

| Function | What it does |
| --- | --- |
| `read_places(me: string, busy: boolean, dt: number): boolean` | every tick, first thing: where the player is, and must the big map be ready? True when that changed. |
| `place_shown(x: number, y: number, shown: boolean): boolean` |  |
| `nearest_place(list: { any }): any` |  |
| `place_blip(id: number?, p: any, check: boolean, make: () -> number?, remove: (number) -> any): number?` | the marker a place should have now: kept, made or removed. `check`: a loaded save can wipe markers |

## `affichage/roue.luau`

VCPDFR: beside the game's weapon wheel (LB or Tab held), what opens the police radio: its icon and the buttons or the key, for the device used last (V.pad) and as chosen in Radio > Parametres. The game does not say that its wheel is up, so the held button decides. Part of V.kit_hud; the main script calls the returned function once.

| Function | What it does |
| --- | --- |
| `draw_wheel_hint()` |  |

## `affichage/screens.luau`

VCPDFR: full panels in the style of the patrol computer (design C, 2026-12-12): locker room, weapon store, shift report. They take the UI kit's focus, so the game ignores the buttons while one is open (the character does not walk or shoot). The panels only show and pick: a pick goes to the same code as the old list menus (V.locker_pick / V.store_pick). Without the kit, or after an error here, the old list menus and the text notice come back. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `open_panel(which: string, rank: number): boolean` | which = "locker" or "store"; false when the old list menu has to do it |
| `open_controls(): boolean` |  |
| `want_report(sh: any): boolean` | called when the shift ends; false when the text notice has to do it |
| `draw_report_card()` | shown at the wheel (part of V.kit_hud) |
| `update_screens(me: string, dt: number)` | every tick, after V.ui_busy is known |

## `affichage/stop_page.luau`

The traffic stop: its question and citation menus. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `result(title: string, text: string)` |  |
| `back_to_talk()` | back to the main talk menu after a sub menu |
| `menu_next()` |  |
| `questions_menu(s: any)` |  |
| `menu_next()` |  |
| `citation_menu(s: any)` |  |

## `carriere/career.luau`

VCPDFR: police work with consequences. Part of vcpdfr.luau (moved out to stay under the script size limit). The main script calls the returned function once, at the place the code used to stand, with the helpers it needs.  * Reputation 0-100 (storage "reputation", start 50): clean work raises it, mistakes lower it. High reputation brings more serious calls, low brings fewer; under C.REP_WARN Internal Affairs warns, under C.REP_SUSPEND the player is suspended and starts again at C.REP_WARN. * Evidence in court: an arrest becomes a case; at booking every charge needs the check that proves it (breath test for DUI, ID for a warrant, ...). Nothing proven = case dismissed. * Shift report: everything of one shift is counted in V.shift (storage "shift") and summed up when the player goes off duty. Every event comes in through V.note(event, ...).

| Function | What it does |
| --- | --- |
| `shift_tick(dt: number)` |  |
| `change_rep(delta: number, why: string, keep_duty: boolean?)` |  |
| `clear_suspension(clock: number)` |  |
| `rep_weight(k: any): number` | weight factor for V.pick_kind |
| `make_case(r: any): any` | the case goes with the prisoner; decided at booking |
| `shift_report()` | --------------------------------------------------------------------- Shift report: the card of lib/vcpdfr/affichage/screens.luau, a text notice without the UI kit --------------------------------------------------------------------- |
| `note(event: string, a: any, b: any)` |  |

## `carriere/departments.luau`

VCPDFR: the career of Jason Duval, one for each department. Whoever starts in Vice Beach is a Cadet there, no matter what he is in Vice City: rank, money, reputation, weapons, uniform and the figures belong to the department. Each department has a patrol zone: the land nearer to its station than to any other. Dispatch calls only there. The Highway Patrol has all of Leonida, and so has SWAT duty. The department on duty uses the saved values every module knows ("xp", "duty_pay" ...). Changing puts them aside as "career_<id>" and brings back those of the other, so no module has to know that there are several. Everything is copied into the database of vcpdfr_core (plugins-source/vcpdfr_core/src/mdt/file.rs) a moment later. When the save file of the mod is gone, the careers come back from there. Changed and reset off duty only: at a station when going on duty, in the radio, or in the police computer. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `uniform_allowed(i: number, row: any?): boolean` | --------------------------------------------------------------------- Changing --------------------------------------------------------------------- The locker offers the uniforms of the department. Of the NOOSE equipment it lends mask, vest and gloves (row.only), which carry no badge. Anything else saved earlier goes back to the standard uniform. |
| `standard_uniform(): number return first_uniform(all.active) end` |  |
| `change_department(id: any): (boolean, string)` |  |
| `career_fresh(): boolean return all.fresh == true end` |  |
| `start_career(station: any)` |  |
| `zone_at(x: number, y: number): string?` |  |
| `in_zone(x: number?, y: number?): boolean` | does the department being played answer calls here? |
| `reset_career(id: any): (boolean, string)` | --------------------------------------------------------------------- Starting again --------------------------------------------------------------------- id of a department, or "all". The last single one can be taken back. |
| `undo_reset(): (boolean, string)` |  |
| `swat_refusal(): string?` | nil: allowed. Else the reason, in words for the player |
| `career_card(): any` | for other mods and plugins: a copy, changing it changes nothing |
| `note(event: string, a: any, b: any)` |  |
| `tell(what: string, ...: any)` |  |
| `career_rows(category: string, _s: any, row: any): { any }` |  |
| `career_action(id: string, value: any): string` |  |
| `show_careers()` |  |
| `update_careers(dt: number)` |  |

## `carriere/locker.luau`

VCPDFR: the locker room at the station (2026-12-11). On duty the station prompt reads LOCKER ROOM and opens the game's list menu: buy gear with duty pay (earned with every XP the mod hands out, see add_xp), or go off duty. Weapons come from the weapon store: bought once, kept, and the picked loadout is handed out every shift (2026-12-18). The native plugin (lib/vcpdfr/technique/native.luau) gives them, Luau cannot. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `earn(xp_amount: number): number` | earned or lost with XP (called by add_xp); returns the dollars |
| `bring_car(me: string)` |  |
| `update_locker(me: string, dt: number)` |  |
| `locker_rows(): { any }` |  |
| `armory_rows(): { any }` | Keep the rifle image and its card position, but expose a genuine, free SWAT kit. The regular armory and its saved purchases remain independent of the SWAT issue. |
| `request_loadout()` |  |
| `loadout_lock(l: any, rank: number): string?` |  |
| `confiscate_weapons(me: string)` | Going off duty: the duty weapons are taken away. _REMOVE_ALL_PED_WEAPONS_OF_CATEGORY (verified h,i32,u32->) with the carry classes 1 to 3 (1.0.2.1 has no REMOVE_ALL_PED_WEAPONS). Switch: C.CONFISCATE ~= false. |
| `clear_weapons(me: string, why: string)` | Start of a shift: Jason's own weapons are cleared (user wish 2026-12-13), then the duty kit is issued. Carry classes 1 to 5 (1 to 3 verified; 4 and 5 for throwables / gadgets are a try, an unknown class just answers false), then _REMOVE_ALL_PED_AMMO (verified h->). Switch: C.CLEAR_ON_DUTY ~= false. |
| `open_store(me: string)` |  |
| `armory_state(w: any): string` | the right-hand column of a weapon row |
| `armory_pick(index: number)` | buy (once), else put the weapon into the loadout or take it out |
| `open_locker(me: string)` |  |
| `quick_repair(me: string)` | radio, page Vehicule: the car you sit in, else yours nearby, repaired on the spot |
| `locker_buy(me: string, index: number)` | runs on the tick after a pick |

## `carriere/modify.luau`

VCPDFR: "Modify Weapon" (design by ChatGPT, 2560 x 1440). Parts are bought once and kept in the armory storage (mods[weapon] = { owned[part], on[slot] }) and mounted again on every new weapon object. Part ids are slot-mod ids (struct a5791c62), the only kind _ADD_WEAPON_OBJECT_COMPONENTS takes. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `fit_mods(weapon: string, gun: string)` |  |
| `mod_tick(me: string, dt: number)` | every tick: a weapon drawn anew is a new object without our parts |
| `draw_mod_images(p: any)` | Draw the icons together with the panel |
| `open_modify(weapon: any, card: number, rank: number): boolean` | from the store, for a weapon that is owned and has parts |

## `carriere/officer.luau`

Becoming a police officer who stands at the station (experimental, off by default) and the way back to the story character; also the search for officers on foot that the prisoner transport uses. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

## `carriere/prosecutor.luau`

VCPDFR: the prosecution. When the evidence of a call reaches the station, each case is weighed: how serious is the crime, how much speaks against the person? Enough: charges, and a bonus on experience and pay that grows with the crime, in full only when everything was secured. Too little: no charges, and nothing at all, not even for the arrest (case.pay, kept back until now). Cases without evidence to hand in (a breath test, a warrant) go to court at once, as before (career.luau). Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `case_severity(case: any): number` |  |
| `prosecute(case: any, pieces: number, scene: any)` | pieces: what arrived for this person; scene: { secured, total } of the shooting, or nil |

## `carriere/uniform.luau`

VCPDFR: uniform on duty and the police relationship group. Part of vcpdfr.luau (moved out to stay under the script size limit). The main script calls the returned function once, at the place the code used to stand, with the helpers it needs.

| Function | What it does |
| --- | --- |
| `forget_uniform()` | called on the first tick of a new game (or after a crash): the save loaded the player's own clothes and old collection ids mean nothing any more |
| `uniform_rows(): { any }` |  |
| `store_outfit_state()` |  |
| `outfit_release(coll: number?)` |  |
| `outfit_copy(ped: string): number?` | a new collection holding what `ped` wears, or nil |
| `outfit_put_on(coll: number, what: string): boolean` | starts loading a collection onto the player; what = "uniform" \| "own" |
| `drop_officers()` | releases every officer copy and deletes the officers we spawned |
| `cancel_swat_uniform(_me: string?, _unload: boolean?)` |  |
| `piece_label(id: string): string` |  |
| `change_piece(me: string, row: any, dir: number)` | uniform shop: the next (dir 1) or previous (-1) choice of a row, shown at once, put on by the tick |
| `take_queued(): boolean` | true once when a selection is waiting and nothing is at work |
| `wear_uniform(me: string)` |  |
| `take_off_uniform()` |  |
| `uniform_owner(me: string, who: string?)` |  |
| `update_uniform(me: string, dt: number)` | every tick: finishes a load, retries finding an officer while on duty |
| `police_sees(me: string)` |  |
| `keep_duty_protection(me: string, dt: number, force: boolean?)` |  |
| `leave_station_protection(me: string)` |  |
| `keep_profile(on: boolean, dt: number)` |  |
| `keep_gate(me: string, on: boolean, dt: number)` |  |
| `keep_station_area(me: string, near: boolean, on: boolean, dt: number)` |  |
| `reset_duty_protection()` |  |
| `join_police(me: string, on: boolean)` |  |

## `commandes/controls.luau`

Persistent keyboard bindings, shared with the Windows launcher through VISE storage.

| Function | What it does |
| --- | --- |
| `parse_bind(text: any): any` |  |
| `binding_text(name: string): string` |  |
| `set_binding(name: string, text: string): (boolean, string)` |  |
| `binding_layout(layout: string): string` |  |
| `reset_bindings(): string` |  |
| `set_radio_pad(id: any): string` |  |
| `radio_pad_tick(dt: number)` |  |
| `radio_pad_hit(strict: boolean?): boolean` | strict: LB first (the open radio uses the D-pad for its lines) |
| `capture_binding(): string?` |  |
| `bind_hit(name: string): boolean` | Exact modifiers preserve the familiar shortcuts. The Shift release grace is retained for mapped keys. |

## `commandes/device.luau`

VCPDFR: which button hints to show, controller or keyboard and mouse: the device used last. Part of vcpdfr.luau; the main script calls the returned function once. V.pad (true = controller labels) is set every tick; drawing code only reads it.

| Function | What it does |
| --- | --- |
| `pick_device(pad: boolean?, connected: boolean, key: boolean, button: boolean, since_key: number): boolean` | pad: the choice so far (nil = nothing used yet) |
| `update_device(dt: number)` |  |
| `label(name: string): string` | the label of a control (C.CONTROLS) for the device in use |

## `commandes/partage.luau`

VCPDFR: sharing the controls with the game. Part of vcpdfr.luau; the main script calls the returned function once. menus      VISE's UI kit switches the game's actions off (enter a car, interact, jump, shoot) while a menu has the focus. On the keyboard walking stays on, so with the radio left open the player walked up to a car and F did nothing. The keyboard radio only needs the arrows, Enter and Backspace: the rest goes to the game. After a menu closes the kit waits until its buttons are let go; one that reads as held (a worn stick, a key kept down) kept the game's actions off with nothing on screen, so that wait is short now. prompts    the game has one interaction at a time: with a TALK prompt on a colleague, or a door prompt, near the player's own car, F and the trunk went to the wrong one unless the player walked into the car. phone      with the game's phone in hand its buttons (D-pad, Y, X) are for the phone, not for the mod; and LB + D-pad must not take the phone out. aiming     the kit reads "back" and "accept" from the game too, where the mouse has them: aiming closed the radio page and a shot chose a line of it. Alt+P      LARP and VISE's keyboard module turn P into the pause button: the game's menu opened over the duty choice.

| Function | What it does |
| --- | --- |
| `pad_plain(button: string): boolean` | a controller button on its own, while the phone is not out |
| `phone_open(): boolean` |  |
| `share_controls()` | every tick once the kit is there: the kit calls Input.block_game through its table |
| `car_reach(me: string): number?` |  |
| `car_first(me: string, d: number): boolean` | must a prompt at this distance leave the button to the player's car? |

## `controles/bord_de_route.luau`

VCPDFR: where a stopped driver parks. The real right edge of the road, and the shoulder beside it when it is free. Part of vcpdfr.luau; the main script calls the returned function once. V.road_edge and V.shoulder: from Leonida Patrol 1.1.18 (Zockernext, GPL-3.0).

| Function | What it does |
| --- | --- |
| `pull_target(x: number, y: number, fx: number, fy: number, ahead: number, right: number): (number, number)` | right of the heading (fx, fy) is (fy, -fx) |
| `lateral(px: number, py: number, x: number, y: number, fx: number, fy: number): number` | metres (px, py) lies right of the line through (x, y) along (fx, fy) |
| `road_edge(x: number, y: number, z: number, fx: number, fy: number): (number?, number?, number?, number?)` |  |
| `shoulder(tx: number, ty: number, z: number, fx: number, fy: number, veh: string): number` | The game's road edge is only the end of the lanes. Metres a car parked at (tx, ty) can go further right on flat, free ground, felt out at its rear, middle and front. shortcut: poles and bins are not seen, only cars and people. |
| `pull_aside(s: any): boolean` | drive a little ahead to the right edge of the road, then stop there. A second call for the same stop (s.pull.retried) measures again from where the car stands now. shortcut: edge unknown = a fixed distance right of the heading at the start, so a bend skews it. |

## `controles/checks.luau`

VCPDFR: checks at a traffic stop (plate, ID, questions, breath test, frisk) and the document cards. Part of vcpdfr.luau (moved out to stay under the script size limit). The main script calls the returned function once, at the place the code used to stand, with the helpers it needs.

| Function | What it does |
| --- | --- |
| `document_status(value: string): string` |  |
| `plate_text(r: Record): string` |  |
| `run_plate(r: Record)` |  |
| `doc_data(r: Record): { [string]: string }` |  |
| `show_license(r: Record)` |  |
| `show_registration(r: Record)` |  |
| `gs(): number` | scale of the glass mock-up (2560 x 1440): the kit draws in its own space (Draw.height()), NOT in game pixels (screen_h made the first showroom panel twice as big, 2026-12-14) |
| `draw_doc(left: number?, top: number?)` |  |
| `id_text(r: Record): string` |  |
| `answer(r: Record, kind: any, q: number): string` | the driver's answer to question `q` |
| `breath_test(r: Record)` |  |
| `drug_test(r: Record)` | Saliva drug test. Whether the person is on something is rolled the first time it is needed (more likely with drugs on them or a drug call); a positive result is a reason to arrest (arrest_justified) and to cite, proven by this test. |

## `controles/command.luau`

VCPDFR: pointing a gun at a person, and shouting commands (user wish 2026-12-11, untested). While the officer holds a gun (WEAPON::IS_PED_ARMED, verified) and aims (CAMERA::IS_AIM_CAM_ACTIVE, research signature) at the person of the stop or the accident scene, the person gets scared: by personality they raise their hands (TASK_HANDS_UP "h,i32,h,i32,i32->", research signature, group "hands") or they stand defiant. The HUD then offers the command button (D-pad Down, Alt+G): 1 "Police ! Montrez vos mains !"   2 "Sortez du vehicule!" (car)   3 "Ne bougez pas!" Each press shouts the line (officer voice clip, text) and makes a scared person obey. A person who obeys does not attack or run (the armed module skips them). Aiming is judged from the officer's facing: forward vector against the direction to the person.

| Function | What it does |
| --- | --- |
| `hands_up(th: any, me: string)` |  |
| `hands_tick(th: any, dt: number)` | load -> intro -> looped idle |
| `hands_drop(th: any)` | the looped clip never ends by itself |
| `cuff_ped(ped: string, car: string?)` | The arrest: a driver gets out of the car, then both play the game's stand_arrest clips (TASK::PLAY_ENTITY_SCRIPTED_ANIM, struct layout checked against the game's code), then the game's handcuff switch (PED::SET_ENABLE_HANDCUFFS, 2nd bool unknown). All research signatures: each step that fails is logged and skipped. |
| `cuffs_busy(ped: string): boolean` | the prisoner gets no new task while the arrest runs |
| `uncuff_ped(ped: string)` |  |
| `update_cuffs(me: string, dt: number)` |  |
| `drop_command_prompt()` |  |
| `update_command(me: string, dt: number)` | every tick on duty |
| `command_prompt(): any` | the button label for the HUD while a threat is active |

## `controles/downed.luau`

VCPDFR: securing somebody who is down after a fight, dead or knocked out, as the police does for its own safety. First Y searches (controles/search.luau), then Y handcuffs: the officer kneels down and cuffs the hands behind the back, the person stays on the ground and does not get up. Only an ambulance takes them away (missions/scene.luau), never the prisoner transport. The game only plays a clip on somebody who is alive for it. So the dead are made alive for the game in the very tick the clip starts, and held still in its last pose afterwards: nobody stands up, nobody moves. Clip, layout and timing (prone_arrest_v2) as measured by github.com/ItsMK1/florinida-fr (GPL-3.0). Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `ped_down(ped: string): boolean` | dead, or lying there knocked out |
| `watch_attackers(me: string, around: { string })` | around = the people near the officer, a few times a second |
| `secure_down(me: string, ped: string, r: any): boolean` | --------------------------------------------------------------------- Handcuffing --------------------------------------------------------------------- |
| `is_secured(ped: string): boolean` |  |
| `next_patient(me: string): any` | the one an ambulance called here comes for |
| `patient_taken(e: any)` | the ambulance has them |
| `update_downed(me: string, dt: number)` | every tick on duty |
| `leave_downed(me: string?)` | off duty, or the script unloads |

## `controles/escort.luau`

VCPDFR: a hand on the arm. The officer leads a cuffed prisoner: they go a step ahead on the officer's right, hands behind the back, walk, run and stop with them. For the officer of the prisoner transport (missions/scene.luau) and for you. How it is done, the clips and the measurements come from Florinida FR by ItsMK1 (GPL-3.0), patrol/native-custody.inc: the prisoner is attached to the officer and plays the game's own cuffed steps, the officer's right arm holds one frame of the arrest clip while the legs stay their own. Where it cannot be done (a wall, a clip that does not load) they simply follow, as before. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `play_arm(ped: string, dict: number, clip: number, phase: number, speed: number): boolean return play(ped, dict, clip, phase, speed, true) end` | a clip on the right arm only; also for the hand on the holster (controles/readiness.luau) |
| `escort_start(leader: string, person: string)` | --------------------------------------------------------------------- For the others --------------------------------------------------------------------- |
| `escort_stop(person: string)` |  |
| `escort_clear()` |  |
| `escort_holds(person: string): boolean` | held right now: no walking task for them, they go along by themselves |
| `escorted_by(leader: string): string?` |  |
| `update_escorts(dt: number)` | every frame |
| `toggle_escort(me: string): string` | --------------------------------------------------------------------- You: a line in the radio takes the arm of the nearest prisoner, and lets go again --------------------------------------------------------------------- |

## `controles/evidence.luau`

VCPDFR: evidence. Illegal finds and the traces of a crime scene go into the backpack the game itself gives the player for loot, worn on the back. From there into the trunk of the patrol car, and from the trunk into the station, to the prosecution (carriere/prosecutor.luau). Only that ends the call: until then dispatch sends no new one. Every piece keeps the name of the person it was found on. Backpack, trunk and waiting cases are saved, a restart loses nothing. hand    what is in the backpack trunk   what lies in the trunk of V.evidence.car; without a car (restart, car gone) in the next patrol car Everything is one press on the context button: V.action_near, shared with bodies (search.luau) and traces (crime_scene.luau). Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `seize(entries: { any }, r: any, scene: string?)` | entries: { id, name }; r: the record they belong to (nil: a crime scene); scene: its number |
| `open_scene(total: number): string` | a shooting with this many traces; returns its number |
| `claim_scene(): string?` | somebody who fired there is under arrest: its traces are for that case (career.luau, make_case) |
| `evidence_due(): boolean` | the call is not over yet: no new one until the evidence is handed in |
| `evidence_holds(case: any): boolean` | true: a matter for the prosecution, now or when the evidence arrives (career.luau, court) |
| `drop_evidence()` | the player gives the case up |
| `choose_action(me: string): any` | a trace at the officer's feet, a body, the bag, a trace a step away |
| `do_action(me: string): boolean` |  |
| `update_evidence(me: string, dt: number)` | every tick on duty |
| `hide_evidence()` | off duty, or the script unloads: nothing is lost, only not shown |

## `controles/interactions.luau`

Citizen movement, removal of restraints, physical vehicle search, and towing.

| Function | What it does |
| --- | --- |
| `uncuff(s: Stop)` |  |
| `follow_label(s: Stop): string` |  |
| `follow_toggle(s: Stop)` |  |
| `follow_tick(s: Stop, me: string, dt: number)` |  |
| `detach_car(car: string): boolean` | Convert a traffic stop to an on-foot stop before a tow removes its car. |
| `search_area(s: Stop, me: string): (string?, number)` |  |
| `begin_vehicle_search(s: Stop, area: string)` |  |
| `search_tick(s: Stop, me: string, dt: number)` |  |
| `vehicle_search_menu(s: Stop, reopen: any)` |  |

## `controles/items.luau`

VCPDFR: the objects a search can find. Every id has a picture, scripts/vcpdfr/items/<id>.png (tools/build-items.py). The texts are the source texts of locales/*.json.

## `controles/readiness.luau`

VCPDFR: the step between talking and drawing, and the flashlight. Hand on the holster: one press, and the officer's right hand rests on the holster while everything else goes on. People see it: most show their hands, a nervous one gets more nervous, an armed one gives up or draws. Doing it to harmless people costs some reputation in the end. Flashlight: part of the equipment (carriere/locker.luau). At night it shows what lies open in a stopped car. The arm is a clip of the game, held by the right arm only, as in controles/escort.luau. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `hand_ready(): boolean return hand ~= nil and hand.shown == true end` |  |
| `drop_holster() take_off("cleared") end` |  |
| `update_readiness(me: string, dt: number)` | every frame on duty |

## `controles/search.luau`

VCPDFR: what a search looks like, and the search of bodies. Every search shows its finds as pictures: one after the other in a menu at the bottom, green = legal, red = illegal. How searches of people and cars work is not decided here: they start from the radio, controles/interactions.luau does the car. New is only the body: while on duty Y searches it (keyboard: the stop key) instead of the game's looting. Pressed again, the person is handcuffed on the ground (controles/downed.luau). Nothing changes hands: the officer finds what the record says (r.carry, r.contraband), everyday things only fill it up. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `car_finds(r: any, area: string): { any }` |  |
| `show_finds(o: any)` |  |
| `hide_finds()` |  |
| `frisk(r: any)` | the radio's line "Palper": the check itself is done at once, as it always was |
| `body_button(me: string): boolean` | Y next to a body: search it, the second time arrest |
| `search_begin(me: string): boolean` |  |
| `update_search(me: string, dt: number)` | every tick on duty |
| `leave_search()` |  |
| `draw_finds(beside: boolean?): boolean` | beside: the radio is open. false = no room for the pictures, the caller shows the text instead |

## `controles/talk.luau`

VCPDFR: what people say and how they behave when they are stopped. Every person gets a personality (polite, annoyed, panicked, cocky, tired, chatty, drunk) the first time they talk. It colours every answer. A person who lies tells a different story when asked twice; an honest one sticks to it. More questions than before, answers drawn from bigger pools, an opening line when a person on foot stops, and a chance that a guilty person on foot runs (see lib/vcpdfr/suspects/foot.luau). Replaces V.answer (checks module) and V.foot_answer (foot module); loaded after both.

| Function | What it does |
| --- | --- |
| `answer(r: Record, kind: any, q: number): string` |  |
| `foot_answer(r: Record, q: number): string` |  |
| `opener(r: Record): string` | the first words of a person on foot who stops for the officer |
| `foot_flee_will(r: Record): number` | --------------------------------------------------------------------- Does a person on foot run? Guilty and scared people do, now and then. --------------------------------------------------------------------- readiness to run, 0..0.65 (used by lib/vcpdfr/suspects/mind.luau as the person's stress limit) |

## `garage/kits.luau`

VCPDFR: the police parts of the two patrol cars of the shop, as learned in game (2026-12-14), so a fresh install offers both cars at once. short model -> { "SLOT:ITEM", ... }.

## `garage/perso.luau`

VCPDFR: what can be changed on a patrol car in the garage, and the full part lists of the made-to-measure cars. options: short model -> row -> choices ("ITEM", or "OPENER+ITEM" when the lamp needs the part that makes room for it). kits: "SLOT:ITEM" lists of a police build put together part by part. The game's own police preset locks the paint slot for good (an added colour is dropped without a word), so only these cars can be painted. Sources: Leonida Patrol 1.1.19 (Zockernext, GPL-3.0) for the kits, LPDFR for GTA VI (GPL-3.0) for the police parts, Florinida Research Library (ItsMK1) for the wheels, Save Garage (NotHGM, GPL-3.0) for the departments of the liveries.

## `garage/shop.luau`

VCPDFR: patrol car shop, the equipment side (design A of the mockup; rework 2026-12-12, untested in game). Car shop (showroom module) -> A on a car you own (or right after buying one): take police parts off / put them back, change the paint. Changes show on the car at once; X pays and keeps them, B puts everything back. Parts are mod items (natives confirmed in game 2026-12-12): VEHICLE::_REMOVE_MOD_ITEM_FROM_VEHICLE h,u32-> / _ADD_MOD_ITEM_TO_VEHICLE h,u32,b->. Paint = the item in slot PAINT1: none = black; other colours are the PAINT1 items from the fixed paint and equipment data of 1.1.13. Part of vcpdfr.luau; the main script calls the returned function once.

| Function | What it does |
| --- | --- |
| `reset_shop_state(car: string)` |  |
| `shop_dress_fast(car: string, model: string, full: any?): any?` | Backup, transport and showroom cars: no scan of the car (2026-12-14: reading its ~150 parts took ~770 ms per 20 parts in game), only the looks: bar, inside lights, livery, push bar, cage and the paint layers, in the order of the learned kit. Paint layers replace what is there; the others go into slots that are empty on an ordinary car. |
| `shop_dress_service(car: string, model: string): any?` | The service parts of the kit on top of a police recipe: its livery, paint, chassis and wear stay |
| `shop_dress_cancel(job: any?)` |  |
| `shop_dress_fast_step(job: any, n: number): boolean` |  |
| `shop_dress_show(car: string, model: string, kit: { string }?): any?` | The showroom car: the same kit, but chassis, wear and dirt stay, and the parts it gets are noted as "on". |
| `shop_start(s: any, car: string, model: string): boolean` |  |
| `shop_revert(s: any): any?` | everything that was not paid for goes back The changes to do come back as a job for V.shop_look_step (nil: nothing to undo), one part at a time. |
| `shop_look_job(car: string, model: string, variant_key: string?): any` | Build the paid look once. The showroom runs one mutation per tick. |
| `shop_look_step(job: any): boolean` |  |
| `shop_apply(car: string)` | The locker can still apply the look immediately to a car it brings up. |
| `shop_step(me: string, dt: number, s: any)` | one tick of the open shop (called by the showroom) |
| `draw_shop_kit(shop: any)` |  |
| `draw_shop_plain(shop: any)` | plain overlay version, only when the game-font HUD is off |

## `garage/shopdata.luau`

VCPDFR: fixed data of the patrol car shop. It used to be learned in game (colours of passing cars, parts of cars the player saw); since 2026-12-21 the shop learns nothing and these values (the learned state of 2026-12-21) are shipped. paints: the PAINT1 items of the 16 colours; items: model -> { slot = item } the shop knows besides the kits.

## `garage/showroom.luau`

VCPDFR: patrol car shop at one fixed place (v4, 2026-12-12, untested in game). One place is enough: the prompt and the car share it. While the shop is open the player is hidden and held still, so it does not matter where he stands; taking a car puts him at the wheel. The catalogue browses models and factory variants without streaming them. A opens the selected preview, B returns to the list. Park your patrol car near the shop and it is the car on show: you change the car you drive instead of getting a new one. Recent previews are reused. A spawned car is an ordinary one of its model; V.shop_dress (shop module) gives it the police parts. Each model has a price and a rank (XP), by its place in the list of models the mod has learned (V.police_models). SET_ENTITY_VISIBLE / SET_ENTITY_COLLISION / SET_ENTITY_COORDS_NO_OFFSET / SET_PED_INTO_VEHICLE (verified). Natives: CAMERA::CREATE_CAMERA_WITH_PARAMS / SET_CAM_COORD / SET_CAM_ROT / SET_CAM_ACTIVE / RENDER_SCRIPT_CAMS / DESTROY_CAM (verified; rotations in RADIANS), ENTITY::FREEZE_ENTITY_POSITION, GET_ENTITY_FORWARD_VECTOR, V.delete_entity (main script), VISE::_CREATE_VEHICLE (heading in RADIANS). Part of vcpdfr.luau; the main script calls the returned function once.

| Function | What it does |
| --- | --- |
| `issued_look_key(model: string): string` |  |
| `shop_ready(): boolean` |  |
| `shop_place_unload()` |  |
| `shop_route()` | locker room row: the way to the shop |
| `shop_place_blips(check: boolean?)` |  |
| `update_shop_place(me: string, dt: number)` | every tick, on and off duty |
| `shop_is_stashed(car: string): boolean` |  |
| `close_showroom(keep: boolean?, now: boolean?)` | keep: the car on show is taken. now: show the player at once (unload), else after the car has had time to go |
| `shop_settle(dt: number)` | every tick, on and off duty: the hidden player comes back |
| `take_show_car(me: string, s: any)` | the car on show becomes the player's car: open, marked, the player at the wheel |
| `shop_to_custom(s: any)` | the paint row of a car the game's preset built: the same model again, made to measure, back in the shop on that row |
| `update_showroom(me: string, dt: number)` | every tick on duty |
| `draw_showroom_kit()` | The panel in the game's own look (UI kit, called from V.kit_hud). |
| `draw_showroom()` | plain overlay panel, only when the kit HUD is off |

## `garage/vehicle_names.luau`

Vehicle names for patrol models learned in game. VISE 0.6.2 vehicle_catalog.hpp (MIT, letilav0). The garage offers the police presets and learned patrol vehicles only. The other names identify learned models.

## `gyrophares/lights.luau`

VCPDFR: emergency lights and siren, light bar kept on while the player is out. Part of vcpdfr.luau (moved out to stay under the script size limit). The main script calls the returned function once, at the place the code used to stand, with the helpers it needs.

| Function | What it does |
| --- | --- |
| `partner_in(veh: string): any` |  |
| `engine_on(veh: string)` |  |
| `engine_start(veh: string)` | a car from the shop was never started: engine on before its lights (GET_IS_VEHICLE_ENGINE_RUNNING "h->b") |
| `restart_lights(veh: string, why: string)` |  |
| `partner_off_wheel(p: any, veh: string)` | the partner leaves the wheel for a free passenger seat |
| `drop_ghost(why: string)` |  |
| `keep_lights(me: string)` | every 0.5 s while on duty |
| `tick_siren(me: string, step: number)` | every tick: the siren and light keys (Q, Shift+Q, Alt, L3) and the steps they start |

## `gyrophares/yield.luau`

VCPDFR: traffic makes room (user wish 2026-12-14, "mach es" for new AI natives). On duty, while the player's car runs its light bar, cars ahead of it in the same direction pull to the right and wait until the patrol car has passed; at a traffic stop, cars that drive toward the stopped cars are halted for a few seconds. The game's nearby-vehicle list only reaches 50-66 m, so the range of 100 m is what the list gives (C.YIELD_RANGE_M caps it). Natives: TASK_VEHICLE_DRIVE_TO_COORD (h,h,v3,f32,i32,u64,i32,f32,f32->, as the pull-over), VEHICLE::BRING_VEHICLE_TO_HALT (h,f32,i32,b,b->, as the scene units), TASK_VEHICLE_DRIVE_WANDER (release). An error switches the group off for the session (V.ai "yield" / "yield_halt"). Never touches our own cars (suspect, backup, scene units, waiting suspect, shop cars) or police. Log prefix: "yield:". Untested in game. With the Rust plugin (plugins/vcpdfr_core.asi) Luau only finds the cars and says which may get orders; the plugin orders them (LeonidaRust/src/yield.rs, with the distances and times) and reports the held ones into V.yielding. Without the plugin no car makes room.

| Function | What it does |
| --- | --- |
| `yield_release_all(why: string)` |  |
| `update_yield(me: string, dt: number)` |  |

## `langues/locale.luau`

Player-facing localization. Game records, dispatch IDs, logs and controls retain their canonical values; translation happens when text is presented to the player.

## `langues/locale_font.luau`

Noto Sans CJK glyphs in a mod-owned texture atlas. The regular VISE font remains in use for ordinary ASCII text. No VISE library changes are needed.

## `militaire/acteurs.luau`

VCPDFR, service militaire : les acteurs (avions, helicopteres, vehicules, bateaux, soldats). * creation un par un, sans bloquer l'image ; ce qui arrive trop tard est retire ; * pilotage des aeronefs par le mod : cap, altitude et vitesse a chaque image. Les taches de vol du jeu ne vont pas loin du joueur et l'avion de ligne doit pouvoir battre des ailes, plonger ou se poser sur commande ; * nettoyage par mission. Un acteur : { h = vehicule, ped = pilote, kind, label, hostile, owner, fly = etat de vol, blip }

## `militaire/affichage.luau`

VCPDFR, service militaire : ce qui se dessine par-dessus le vol. cadres sur les cibles (rouges quand elles sont dans l'axe, « TOUCHE » quand un tir porte), missiles, objectif ; vitesse, altitude, coque et leurres en bas ; les trois reponses radio. compute() tourne avec la logique et range des positions a l'ecran ; draw() ne fait que dessiner.

| Function | What it does |
| --- | --- |
| `draw_military()` |  |

## `militaire/armement.luau`

VCPDFR, service militaire : ce que touchent les armes de l'appareil, et les menaces. Les tirs sont ceux du jeu (canon et missiles du LAZER et des helicopteres). Le mod ne tire pas : il regarde ce qui est touche. missile du jeu   suivi jusqu'a la cible ;            explosion  tout pres d'une cible ; degats           la sante de la cible baisse ;       canon      rafale tenue sur la cible (elle peut etre trop loin pour que le jeu calcule ses impacts) leurres          trompent un missile qui approche ; un virage serre peut suffire

## `militaire/catalogue.luau`

VCPDFR, service militaire : la base, les appareils, les grades, les lieux et la liste des missions. Des donnees seulement. Coordonnees : catalogue des lieux de VISE (build 1.0.2.1) ; x = est, y = nord.

## `militaire/dialogues.luau`

VCPDFR, service militaire : parler par radio a un equipage. Une conversation = des echanges. L'equipage dit quelque chose, le joueur a trois reponses (croix gauche, haut, droite ou 1, 2, 3 : pas de menu, l'avion reste pilotable), et le score monte ou descend. La mission decide de la suite avec ce score. Un pirate a un caractere : le meme ton ne marche pas avec tous. Ses phrases donnent l'indice.

## `militaire/missions.luau`

VCPDFR, service militaire : le deroulement des missions. Une mission = un identifiant du catalogue et deux fonctions : start (quand l'appareil est en vol) et tick (chaque image). m.status / m.sub / m.goal alimentent le HUD ; X.finish est la seule sortie, avec le nettoyage.

## `militaire/service.luau`

VCPDFR, service militaire : pilote a la base Mile Zero Air Station. Un service a part, sans lien avec la patrouille et le SWAT : on est policier ou militaire, jamais les deux. Ce module tient le service (prise, fin, protection, tenue), l'appareil, l'ailier, les propositions de mission, la carriere, les touches, la radio et le HUD. Il tourne dans son propre vise.on_tick : une erreur ici ne touche pas la police. catalogue    donnees         acteurs    creation et vol        armement   tirs qui portent, leurres dialogues    negociations    missions   deroulement            affichage  reperes et reponses a l'ecran

| Function | What it does |
| --- | --- |
| `mil_career()` |  |
| `mil_near_base(me: string): boolean` |  |
| `mil_at_duty(me: string): boolean` |  |
| `mil_area(me: string): boolean` |  |
| `mil_place_blips(check: boolean?)` |  |
| `mil_end(me: string?, quiet: boolean?)` |  |
| `mil_keys()` | --------------------------------------------------------------------------- Touches. Appelee par le script principal a la place des touches de police, jamais quand un menu est ouvert. --------------------------------------------------------------------------- |
| `mil_rows(category: string, _s: any, row: any): { any }?` |  |
| `mil_action(id: string, value: any, me: string): string?` |  |
| `mil_hud(_me: string): any` | --------------------------------------------------------------------------- HUD : les memes champs que la patrouille (hud_unit.luau), mil = true pour les couleurs --------------------------------------------------------------------------- |
| `mil_tick(dt: number)` | appelee par son propre vise.on_tick, apres la boucle principale |
| `mil_unload(reason: string?)` |  |

## `missions/calls.luau`

VCPDFR: the dispatch calls, as data. Loaded by vcpdfr.luau with require(); add a call here, no code needed.  Fields of a call: id            unique word; the radio plays "kind_<id>" if that clip exists title, brief  what dispatch says (brief ending " near you." / " in your area." is rewritten to name the place when the call is across the map) weight        how often it comes up compared to the others (default 1) flee          chance the driver does not simply comply (see moods) moods         optional exact chances { flee_early, flee_late, stall }; the rest complies. Without it the moods come from flee. warrant, contraband   chances for the driver's record stolen, dui, violation  flags the record and the citation checks use start_pursuit the chase starts as soon as the suspect is found record        fixed record fields, e.g. { license = "Suspended" } far           false = always near the player (default: a place 300 m - 1.5 km away) places        kinds of place the call happens at: gas, shop, bank, bar, auto, gym require_place do not offer the call without finding a matching point of interest shootout      { team one, team two }; zero in team two means hostility toward the officer high_risk     reported armed threat eligible for SWAT; shootouts are always eligible weapons       repeating list of native weapon IDs for the scripted actors day, night    weight factor by the game clock (night = 21:00 - 5:00) twists        { { chance, after, text, record, mood } }: dispatch passes on a new report while you look for the suspect (one per call) scene        "accident": no suspect; two traffic cars are staged as a crash (lib/vcpdfr/missions/scene.luau) Calls on foot (lib/vcpdfr/suspects/foot.luau): on_foot       the suspect is a pedestrian; walk up and talk crime         "theft" \| "drunk" \| "disturbance" \| "suspicious" drunk         the person has been drinking (like dui, without the car) carry_item    { text, arrest, theft, chance }: what a frisk finds arrest_chance chance the crime alone justifies an arrest (e.g. threats)

## `missions/crime_scene.luau`

VCPDFR: the traces of a shooting. When the shots are over, numbered markers show what is to be secured: the weapons of the suspects, cartridge cases where shots were fired, and a photo of the scene. Each one goes into the evidence bag (controles/evidence.luau). Nobody has to: whoever drives away leaves it to forensics. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `note_shot(me: string)` | from the main script while the officer shoots |
| `start_crime_scene(peds: { string })` | peds: the suspects who lie there |
| `trace_in_reach(me: string): (any, number)` |  |
| `take_trace(me: string): boolean` |  |
| `update_crime_scene(me: string, dt: number)` | every tick on duty |
| `leave_crime_scene()` |  |
| `draw_crime_scene()` | the numbered markers, and the camera while a photo is taken |

## `missions/dispatch_rotation.luau`

Dedicated, persistent randomness for the dispatch catalogue. It never changes the RNG used for suspect behaviour, evidence, spawning or the equipment menus.

## `missions/places.luau`

VCPDFR: places dispatch can send you to (shops, gas stations, bars, banks). Taken from the VISE world POI catalog (plugins/vise-menu/src/world_poi_catalog.hpp): name, x, y, z, kind (gas, shop, bank, bar, auto, gym). Data only; loaded with require().

## `missions/radar.luau`

VCPDFR: patrol radar (its numbers are drawn by V.draw_unit in the HUD module) and random events (user wish 2026-12-11, untested). Radar: on duty in a car it shows the patrol car's speed, the speed of the car right ahead (same lane, up to 70 m) and its tag. No tag native is verified, so each car gets a made-up tag that stays the same for that car (V.plate_of) and is the one the stop's record uses later. Random events: every 50-120 s, while nothing else is going on, a traffic car near you starts driving badly (red light runner, speeder, weaving driver): wander task with the aggressive style (V.ai group "event", an error switches it off). A yellow marker follows it. Pull it over and the stop is justified (+XP, the matching offence on the ticket). Speeds are shown in mph. The speed limit is unknown, so a car over C.RADAR_FAST_KMH is shown red.

| Function | What it does |
| --- | --- |
| `plate_of(veh: string): string` | one stable tag per car handle |
| `update_radar(me: string, dt: number)` |  |
| `update_events(me: string, dt: number)` |  |

## `missions/scene.luau`

VCPDFR: accident scene (a call with a staged scene, not a suspect), tow truck and ambulance. Part of vcpdfr.luau; the main script calls the returned function once.  The accident is built from two real traffic cars near the player (no spawn needed): the second car is moved against the first, both are frozen where they stand, damaged (engine health) and the drivers get out and wait beside them. The player talks to both drivers (what happened, ID, breath test, injuries), examines the scene, cites the driver at fault, and asks for an ambulance and a tow truck. Those two units are spawned 40 m behind the scene (VISE::_CREATE_VEHICLE / _CREATE_PED, as the backup unit), drive up with TASK_VEHICLE_DRIVE_TO_COORD, work for a while and leave. A tow truck that cannot be spawned still takes the cars (they are deleted after a delay). Experimental, untested.

| Function | What it does |
| --- | --- |
| `begin_scene(me: string, kind: any, _place: any?): boolean` |  |
| `clear_scene(gone: boolean, why: string?)` | the scene ends: persons and cars are handed back to the game (frozen cars must be unfrozen!) |
| `request_service(me: string, role: string)` |  |
| `request_van(ped: string, picked_up: () -> ())` | prisoner transport: the van comes to the prisoner, takes them and drives off |
| `van_coming(ped: string): boolean` |  |
| `update_services(me: string, dt: number)` |  |
| `clear_services(gone: boolean)` |  |
| `open_backup_menu(me: string)` | Alt+B, LB + D-pad Down in the field, or the F4 service menu. |
| `open_scene_talk()` | the stop key next to a driver of the scene |
| `scene_hud(h: any, me: string)` | the HUD block of an active scene |
| `update_scene(me: string, dt: number)` |  |

## `missions/shootout.luau`

Multi-suspect dispatch calls. Queue one spawn and one weapon request at a time. Armed actors can engage the officer while the rest of the scene is still being prepared.

| Function | What it does |
| --- | --- |
| `release_actor(ped: string)` | one of them is under arrest: no longer ours, clear_shootout leaves them alone |
| `clear_shootout(me: string?, reason: string?, unloading: boolean?)` |  |
| `begin_shootout(me: string, kind: any, place: any): boolean` |  |
| `check_shootout_scene(me: string): boolean` |  |
| `end_shootout(done: boolean)` | the traces are secured, or left to forensics (crime_scene.luau) |
| `update_shootout(me: string, dt: number)` |  |

## `radio/central.luau`

VCPDFR: what dispatch can do for you over the radio, beyond the calls. advice        first line of the radio: the most useful thing to ask for right now plate file    checks the car ahead (the one on the radar) and keeps the last answers; a car stopped later is the same one wanted car    a real car of the traffic to find with its model, its plate and a position that gets refreshed units         who is with you, how far, and a way to send one unit back shift orders  three objectives a shift, one of them followed on the HUD distress      10-78: units, ambulance and, in a pursuit, chase cars and the helicopter GPS routes    stations and the current call; shift figures radio.luau asks for the rows, the main script's radio action hands the choices over, all of it runs in the gameplay tick. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `read_plate(veh: string, asked_for: boolean?): boolean` |  |
| `known_kind(kind: any, veh: string): any` | begin_stop asks both: a car that was checked (or is searched for) keeps its file, and a guilty driver may run |
| `known_record(kind: any, veh: string): any` |  |
| `clear_bolo(why: string?, keep: boolean?)` | keep = the car now belongs to a stop |
| `forget_orders() shift = nil end` |  |
| `shift_order(): any` | the followed order for the HUD: { text, done, goal } |
| `note(event: string, a: any, b: any)` |  |
| `central_rows(category: string, s: any, row: any, list: { any }?): { any }?` | radio.luau: extra lines for a page it already has (added to `list`), or a whole page of ours (returned) |
| `central_action(id: string, value: any, me: string): (boolean, string?)` | main script, radio action: true = it was one of ours, and the note for the radio's screen |
| `update_central(me: string, dt: number)` | --------------------------------------------------------------------------- Every tick on duty, and the end of the shift --------------------------------------------------------------------------- |
| `central_off()` |  |

## `radio/mdt.luau`

VCPDFR: the police computer (MDT) in the browser, the side of the game. The plugin vcpdfr_core runs the page and keeps the files (plugins-source/vcpdfr_core/src/mdt); this module tells it what happens and carries out what the page asks for. out   facts, one small event each: people, cars, cases, evidence, calls, photos, shifts and what is true right now in    orders. A button on the page is a row of the radio: the same check, the same action, nothing the radio cannot do The page only knows what the officer found out: papers after the ID check, a car after its plate was run. Other modules report through V.tell(what, ...); it is missing without this module, so they ask first. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `show_license(r: any)` |  |
| `show_registration(r: any)` |  |
| `make_case(r: any): any` |  |
| `tell(what: string, ...: any)` |  |
| `file_evidence(item: any, shot: string?): string` | a piece of evidence gets its number (evidence.luau); shot = the photo taken of it |
| `take_picture(): string?` | the game's picture as it is now; returns its number |
| `note(event: string, a: any, b: any)` |  |
| `mdt_order(id: string, fn: (any) -> ()) orders[id] = fn end` |  |
| `mdt_drop(into: string, id: string) push({ op = "drop", into = into, id = id }) end` |  |
| `mdt_open(): string` | the row in the radio |
| `mdt_message(title: string, text: string)` | for other mods (technique/api.luau): a line in the journal, with a notice on the page |
| `update_mdt(me: string?, dt: number)` | every tick, on duty or not |

## `radio/radio.luau`

VCPDFR: a single handheld police radio using VISE's own UI kit. The UI handler only records a selection. The gameplay tick verifies and executes it once.

| Function | What it does |
| --- | --- |
| `radio_page(category: string): (string?, { any }?, string?)` | The same pages for the police computer (mdt.luau), and a press on one of their rows: checked again here, then carried out. |
| `radio_press(category: string, index: any, id: any, value: any, me: string): (boolean, string?)` |  |
| `radio_message(t: any)` |  |
| `radio_draw_panel(w: number, h: number): boolean` |  |
| `open_radio(category: string?): boolean` |  |
| `radio_may_open_dialog(): boolean` |  |
| `radio_dialog(title: string, entries: { any }, opts: any): (boolean, string?)` |  |
| `radio_active(): boolean` |  |
| `talk_in_reach(me: string, stopped: any, scene_near: any, cop_near: any): boolean` | Y is a contextual shortcut to the same action as the Citizen page. Outside a nearby interaction it leaves the game's Y input untouched, and so it does next to the player's own car. |
| `radio_quick_talk(me: string, stopped: any, scene_near: any, cop_near: any): boolean` |  |
| `radio_shortcuts(): boolean` |  |
| `radio_holds_target(): boolean` |  |
| `close_radio_dialog()` |  |
| `radio_tick(me: string, dt: number)` | Execute the queued action once, on the gameplay tick rather than the UI callback. |

## `radio/voice.luau`

VCPDFR: dispatch and officer radio voice clips. Part of vcpdfr.luau (moved out to stay under the script size limit). The main script calls the returned function once, at the place the code used to stand, with the helpers it needs.

| Function | What it does |
| --- | --- |
| `set_voice_language(id: string)` |  |
| `voice_place(x: number, y: number): string` | clip id for the area around a world point |
| `voice_pick(stem: string, n: number?): string` | one of stem_1 .. stem_n (default 2) |
| `voice_has(id: string): boolean` |  |
| `say(ids_in: { string }, append: boolean?)` | replace whatever is being said with these clips (append = after it) |
| `voice_place_name(): string` | the area's name around the player, for text |
| `area_of(me: string?): string` | the area id around the player ("none" when far from every named place) |
| `radio_stop(r: Record)` | Jason calls the stop in (10-50, area, tag), dispatch answers with the plate |
| `radio_id(r: Record)` |  |
| `update_voice(dt: number)` | every tick |

## `renforts/air_support.luau`

Aerial support for the coordinated pursuit: a Police Maverick made in the air behind the player, then its pilot, then the game's own helicopter chase. Three tries, then the player is told; the ground units continue the mission.

| Function | What it does |
| --- | --- |
| `clear_air_support(me: string?)` | also called when the script goes away: an aircraft in the air would stay there without anyone to steer it |
| `update_air_support(me: string, dt: number)` |  |

## `renforts/backup.luau`

VCPDFR: backup unit and radio traffic. Part of vcpdfr.luau (moved out to stay under the script size limit). The main script calls the returned function once, at the place the code used to stand, with the helpers it needs.  Backup (experimental): a patrol car (VISE::_CREATE_VEHICLE, as the locker) and an officer (VISE::_CREATE_PED, as the hidden driver) appear C.BACKUP_SPAWN_M behind the player, the officer is seated at the wheel, lights on, and drives to the player (TASK_VEHICLE_DRIVE_TO_COORD, the pull-over task) or, in a pursuit, to the suspect car. On scene it parks behind your car with the lights on. A unit that belongs to a call stays until the call ends; without a call it leaves after C.BACKUP_STAY_S. It also clears when the player is far away. Up to C.BACKUP_MAX units, one per task (V.backups): "assist" (the above), "chase" (TASK_VEHICLE_CHASE on the fleeing driver) and "lane" (parks behind the stopped car).  With the Rust plugin (plugins/vcpdfr_core.asi, "backup" in vcpdfr.core.pong) the driving of a manned unit runs there (LeonidaRust/src/backup.rs, its copy of the numbers below): lights and siren, patrol and approach, pursuit, lane, parking. Request, spawn, road points, group time, release and radio stay here. Without it there is no backup.  Radio: other units talk on the radio now and then (text), and the player can send short codes from the F4 menu (10-4, Code 4, 10-8, status).

| Function | What it does |
| --- | --- |
| `stage_unit_vehicle(car: string, staged: boolean)` |  |
| `is_backup_car(h: string): boolean` |  |
| `find_near(list: { string }, model: string, x: number, y: number, r: number, want_empty: boolean, skip: { [string]: boolean }?): string?` | the first ped or vehicle of this model in the list within r of (x, y); never a backup unit's car |
| `can_secure(s: any): boolean` | a suspect car that stands, whether or not the mod already calls it "stopped" (an ignored pull over leaves it "locate") |
| `unit_refusal(task: string): string?` | why a unit for this task cannot be requested now (nil = it can) |
| `trail_spot(x: number, y: number): { number }?` | nearest point of the trail 15-45 m away: for on foot or without traffic (the car must be close to be found) |
| `closer_road_spot(me: string, own: string, want: number, lo: number, from: { number }?): { number }?` | A road point around the officer that he does not see and where nothing stands: a unit starts there, or gets past a jam. From the side of `from` first, else from behind him. The car faces him, against the traffic if need be. |
| `unjam(me: string, u: any, d: number, dt: number, near: number): boolean` | A unit on its way (`u.car`, `d` metres to go) that is jammed, goes round in circles or is left behind goes on from a nearer road point. Never before the officer's eyes. True: it was moved, its order must be given again. |
| `jump_to_far(car: string, far: { number }, me: string): number` | moves a freshly spawned car to a road point far away (hidden for the jump), facing the player |
| `release_backup(why: string?, gone: boolean?, b: any?)` | the unit leaves: everyone gets back in, it drives off on its own (DRIVE_WANDER) and is removed out of sight |
| `retire_service(car: string, ped: string, passenger: string?, seat: number?)` | Prisoner van, tow truck, ambulance: same way out as the units. They were deleted where they stood, driver first, and the van stayed behind on the road with the prisoner in it. |
| `finish_incident_backups(incident: any)` |  |
| `update_backup_retiring(me: string, dt: number)` |  |
| `request_backup(me: string, task: string)` |  |
| `update_backup(me: string, dt: number)` |  |
| `update_chatter(dt: number)` |  |
| `radio_code(id: string)` |  |

## `renforts/backup_crew.luau`

VCPDFR: which patrol car and uniform a backup unit gets, and the crew of a NOOSE vehicle. Loaded by lib/vcpdfr/renforts/backup.luau with the same helpers. The Rust plugin only knows the car and its driver: the two other tactical officers are spawned, armed, taken out and put back here.

| Function | What it does |
| --- | --- |
| `pick_patrol_unit(): any` | { model, preset, ped }: never the same car and livery, nor the same officer, as the last unit or one still with you |
| `backup_members(b: any, living: boolean?): { any }` | { ped, seat } of the driver and the crew that still exist; living = only those alive |
| `backup_crew_cancel(b: any)` | the unit goes before its next officer has appeared: he is removed when he does |
| `update_backup_strays(me: string, dt: number)` |  |
| `backup_crew_spawn(me: string, dt: number, b: any): boolean` | --------------------------------------------------------------------- The crew gets in: one officer after the other, near the player like the driver. True once the vehicle can leave. --------------------------------------------------------------------- |
| `backup_crew_arm(dt: number, b: any)` | --------------------------------------------------------------------- A Duke 556 for each of them. The weapon channel carries one request at a time. --------------------------------------------------------------------- |
| `backup_crew_scene(dt: number, b: any)` | --------------------------------------------------------------------- On scene they get out with the weapon in hand; when the unit drives on they are back in their seats --------------------------------------------------------------------- |
| `backup_crew_promote(b: any): boolean` | the driver was shot on scene: the next officer takes over his place in the unit |

## `renforts/backupmenu.luau`

VCPDFR: backup menu along the bottom of the screen (hold D-pad Up), design "Backup-HUD" (2026-12-17). It does NOT take the UI focus: steering and gas stay with the player, only D-pad, A and B are read. Panel, text and icons are drawn by the UI kit (V.draw_backup_menu). Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `open_backup_panel(): boolean` | false = no kit: the caller shows the old list menu |
| `up_held(free: boolean): boolean` | true once when D-pad Up alone has been held long enough (a short press stays the game's) |
| `backup_menu_keys(on_duty: boolean)` | every tick: the menu's own buttons |
| `draw_backup_menu()` |  |

## `renforts/braquage.luau`

VCPDFR: colleagues who get out and help. After a pursuit they hold the driver at gunpoint, and they fire back when he attacks. Used by the backup units (backup.luau) and the patrol partner (partner.luau).

| Function | What it does |
| --- | --- |
| `help_target(): (string?, string?, boolean)` | the driver to help with, his car, and whether he is attacking; nil when nobody is needed |
| `help_stop(ped: string)` |  |
| `help_step(ped: string, dt: number, weapon: string): boolean` | every tick for one officer near the stop; true while he is busy with the suspect |

## `renforts/group.luau`

VCPDFR: an officer in the player's own ped group. Used by the patrol partner (lib/vcpdfr/renforts/partner.luau) and by the F4 test button. The game's group AI does the work: follow, get in, get out, fight along. This module gives NO task orders after the join; it only sets the officer up and watches. Same setup as the vise-menu bodyguards (VISE 0.4.0, trainer.cpp configure_bodyguard) plus two guards against pulling the player out of the car. One failing native switches the experiment off for the session (V.ai_off.group). With the Rust plugin (vcpdfr_core, "group" in vcpdfr.core.pong) the watch step (join check, wheel, boarding help, attack on the player) runs there; setup and release stay here. Without it nobody joins the group. Log prefix: "group:". Confirmed in game 2026-12-12 with the test button: got into the passenger side, got out with the player, fought the armed attacker. Use as the partner is untested.

| Function | What it does |
| --- | --- |
| `group_hold(on: boolean)` | "wait here": out of the group but still ours; back in when released from waiting |
| `group_unload(reason: string?)` | script unload. On a reload the partner stays as they are: the new version takes them back (V.load_work). |
| `group_release(why: string)` |  |
| `group_start(me: string, cop: string, on_end: ((why: string) -> ())?): boolean` | Takes `cop` into the player's group. on_end(why): called once when they are out again, whatever the reason (nil = the F4 test). Returns false when it did not work (on_end is not called then). |
| `group_ready(): boolean` | the partner waits for this before joining (a script reload is faster than the plugin's pong) |
| `update_group(me: string, dt: number)` | every tick, on and off duty |

## `renforts/parked_support.luau`

Parked support units for roadblocks and tactical scenes. Vehicle creation is staged within the player's streamed entity list, then moved to a checked destination. GET_CLOSEST_VEHICLE is unsafe on this build and is never used.

| Function | What it does |
| --- | --- |
| `cancel_park_support(owner: any,me: string?,unloading: boolean?)` |  |
| `clear_park_supports(me: string?)` |  |
| `request_park_support(owner: any,anchor: any,model: string,officer: boolean,look: any?)` |  |
| `update_park_supports(me: string,dt: number)` |  |

## `renforts/partner.luau`

VCPDFR: patrol partner: talk to officers, ride together. Part of vcpdfr.luau (moved out to stay under the script size limit). The main script calls the returned function once, at the place the code used to stand, with the helpers it needs.

| Function | What it does |
| --- | --- |
| `release_partner(why: string?)` |  |
| `take_partner(cop: string)` |  |
| `open_cop_menu(cop: string)` |  |
| `cops_around(me: string): { string }` |  |
| `scan_cop_near(me: string)` |  |
| `show_cop_prompts(me: string)` |  |
| `calm_cops(me: string)` |  |
| `release_calm()` |  |
| `calm_off_duty(me: string, dt: number)` | Off duty too (2026-12-12): the officers around the station reacted to the player getting into a police car (it looks like a carjack to the game) and attacked. Calm them as on duty, but only there: done everywhere, no officer in the city ever reacted to the player off duty. |
| `forget_cop_near()` |  |
| `partner_works(p: any, dt: number)` |  |
| `partner_keeps_up(me: string, p: any, dt: number)` |  |
| `partner_in(_veh: string): any` | lights.luau put a partner left in the car behind the wheel to keep the light bar on. The group AI gets out with the player, so nobody is moved around any more: the hidden driver (V.ghost) keeps the bar on instead. |
| `update_partner(me: string, dt: number)` |  |

## `renforts/roadblock.luau`

Roadblock planning inspired by Florinida FR 0.7.0 (GPL-3.0). Uses VISE's asynchronous spawn interface and the existing Leonida pursuit state.

| Function | What it does |
| --- | --- |
| `clear_roadblock(me: string?, reason: string?, unloading: boolean?)` |  |
| `request_roadblock(me: string, mode: string)` |  |
| `roadblock_crossed(site: any,from: any,to: any,side: number,span: number): boolean` | Intersect the actual path between two frames with each confirmed strip. A point on a parallel road, above it, or beyond the physical strip cannot hit. |
| `update_roadblock(me: string,dt: number)` |  |
| `extra_radio_action(id: string,value: any,me: string): string?` |  |

## `sdk.luau`

VCPDFR: what a plugin builds on. Laid out like the API of LSPD First Response, so that whoever wrote callouts for LSPDFR finds the same names here: Plugin, Callout, Functions, Events, GameFiber, World, Game, Ped, Vehicle, Blip, Vector3. Own code, nothing of LSPDFR is in it. Described in docs/PLUGIN-SDK.md with a complete example in examples/plugins/.  local SDK = require("vcpdfr/sdk")  This file holds the shapes only; technique/plugins.luau fills in what they do. A plugin runs inside VCPDFR, not beside it.

## `suspects/armed.luau`

VCPDFR: armed drivers who do not simply sit there after a traffic stop (user wish 2026-12-11, untested). A driver who carries a gun (robbery suspect, a handgun found by the record) may, a few seconds after the car stopped, show a warning sign and then * get out and come at the officer with their fists (TASK_COMBAT_PED, research signature, the same experiment as the partner combat test; error switches group "combat" off), or * get out and run on foot (TASK_FLEE_PED, group "footflee"). With our own plugin (plugins/vcpdfr_gear.asi, see lib/vcpdfr/technique/native.luau) the suspect really gets a pistol before the fight and shoots (C.ARMED_SHOOT). Without the plugin the fight is the old fist fight. A subdued suspect (health under 55 % of the start, or after 60 s) gives up and the stop goes on as a normal stop with the driver out. Stages: "armed_fight", "armed_run".

| Function | What it does |
| --- | --- |
| `is_armed(r: any): boolean` |  |
| `bail_out(s: Stop, me: string)` | an unarmed driver leaves the car and runs (types "pro" and "runaway") |
| `update_armed(s: Stop, me: string, dt: number, d: number): boolean` | every tick of a stop; true = this stage is handled here (the caller stops) |

## `suspects/foot.luau`

VCPDFR: calls on foot (shoplifting, public intoxication, disturbance, suspicious person). The suspect is a pedestrian from the game's nearby-people list near the call's place; the officer walks up, the person stops (tasks cleared, kept with V.keep_driver) and the talk menu opens like at a car. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs. The stop is a normal Stop with foot = true and vehicle = driver = the person.

| Function | What it does |
| --- | --- |
| `foot_arrest_ok(r: Record): boolean` | crimes on foot that justify an arrest (theft goods count through carry.arrest) |
| `foot_record(r: Record, kind: any)` | fill the record with what the call says happened |
| `is_person(me: string, h: string, ref_z: number?): boolean` | A person, not an animal, standing on their feet at street level, not dealt with before (2026-12-14: a woman in a bush and a person on a roof were marked as suspects). `ref_z`: the height of a person standing on the street at the place (probed, V.street_at; the catalog z of a place can be its roof), else the officer's own. |
| `foot_found(me: string, kind: any, best: string)` | a person for the call exists (picked from the people around, or made by lib/vcpdfr/suspects/suspect.luau) |
| `find_foot_suspect(me: string, kind: any, place: any?): boolean` |  |
| `foot_contact(s: Stop, me: string)` | the person stops when the officer is close and on foot |
| `foot_flee_start(s: Stop, me: string): boolean` | first order to run. false = the flee task is not available (the person stays) |
| `foot_flee_tick(s: Stop, me: string, dt: number)` | every tick while the person runs: watch the speed, speed a walk up, repeat the order |
| `update_foot_stop(s: Stop, me: string, dt: number, d: number)` |  |
| `foot_got_away(s: any, d: number, dt: number): boolean` | After C.FOOT_CHASE_S the chase is lost once the officer stays behind for C.FOOT_BEHIND_S (a longer chase: for half of it). It never ends while he is close, however long it takes. |
| `foot_to_car(s: Stop, me: string, car: string)` |  |
| `release_foot(s: Stop)` | a stop on foot ends: the person goes back to their own business |
| `foot_answer(r: Record, q: number): string` |  |
| `foot_questions_menu(s: Stop)` |  |
| `menu_next()` |  |
| `menu_next()` |  |
| `menu_next()` |  |
| `foot_citation_menu(s: Stop)` |  |
| `menu_next()` |  |
| `menu_next()` |  |
| `open_foot_menu(s: Stop)` | the talk menu of a stop on foot |
| `menu_next()` |  |
| `menu_next()` |  |
| `menu_next()` |  |
| `menu_next() V.open_foot_menu(s) end` |  |
| `menu_next() V.open_foot_menu(s) end` |  |

## `suspects/imprevus.luau`

VCPDFR: random turns of events. A suspect who stopped after a chase may drive off again, shoot or run; a person on foot may attack; dispatch passes on news about a car; the driver at fault may leave an accident on foot.

| Function | What it does |
| --- | --- |
| `after_pursuit(s: any, runs: boolean)` | the chase just ended; `runs`: the car can still drive |
| `defies(s: any): boolean` |  |
| `foot_surprise(s: any)` | first contact with a person on foot |
| `update_surprise(s: any, me: string, dt: number, d: number): boolean` | every tick of a stopped suspect; true = he is gone again. Handcuffs or an open door end it. |
| `any_twist(s: any): any` |  |
| `scene_surprise(sc: any, me: string)` | an accident: the driver at fault runs when the officer walks up. The scene ends, a chase on foot begins. |

## `suspects/mind.luau`

VCPDFR: stress and warning signals for people on foot (roadmap phase 2.1 / 2.5). A person who is stopped on foot is no longer a dice roll at the moment the officer comes close: they carry a stress value (0-100) that rises as the officer approaches, when the siren is on, with a second unit near, and faster for a guilty or panicky person. Before they bolt they show warning signs (a look, a hand in a pocket) so a careful officer can step in: a calm approach (slow, no siren) keeps the stress down. When the stress passes the person's own limit they run (lib/vcpdfr/suspects/foot.luau does the running). Needs lib/vcpdfr/controles/talk.luau (personalities, V.persona_of) loaded first.

| Function | What it does |
| --- | --- |
| `mind_new(s: Stop, willing: number)` | willing: the person's readiness to run, 0..0.65 (from V.foot_flee_will) |
| `mind_tick(s: Stop, me: string, dt: number, d: number, forced: boolean): boolean` | every tick while the person has not yet been reached. True = they bolt now. |

## `suspects/pool.luau`

Spawn pools for own suspects (generated from the VISE vise-menu catalogs vehicle_catalog.hpp / ped_catalog_data.hpp, MIT). Model hashes as hex digits without 0x (the loader adds the prefix).

## `suspects/suspect.luau`

VCPDFR: own suspects (user wish 2026-12-13). A call no longer picks a random car out of the traffic or a person standing around: dispatch makes its own suspect (VISE::_CREATE_VEHICLE / _CREATE_PED, as the backup unit), a civilian car with a driver (sporty ones for speed calls) on the road near the call, or a person at the place of a call on foot. When anything fails (model, spawn, entity not found) the old search of the traffic takes over, so a call never dies because of this module. Untested in game. Log prefix: "suspect:". V.spawn_suspect(me, kind, place) -> true when a job was started (false: use the old search) V.update_spawn_suspect(me, dt)   every tick on duty

| Function | What it does |
| --- | --- |
| `ground_z(x: number, y: number, zref: number): number?` |  |
| `unit_spot(me: string): (number?, number?, number?, number?, string?)` |  |
| `trail_back(pts: { { number } }, x: number, y: number): { number }?` | A start point on the player's own way: about 90 m of driving back along the recorded trail, facing the way the player drove. By straight distance alone it could be a side street, and the unit had to turn round. nil = no usable trail. |
| `is_on_road(x: number, y: number, z: number): boolean` | Use the value-only road query documented for 1.0.2.1. The node query takes aligned out-pointers and is not needed here. |
| `foot_street_z(me: string, place: any?): number?` | The POI marker can sit above street level. Use the officer's ground and, when available, a vehicle already driving on the road near the scene to follow the local slope. |
| `foot_ground_z(x: number, y: number, street: number): (number?, boolean?)` | nil, true: a roof covers the spot. Buildings without an interior have ground under them too, and suspects stood locked inside (29/12/2026). Trees and bridges count as a roof: another spot is tried. |
| `roof_z(x: number, y: number, street: number): number?` | a low, flat roof a gunman can stand on: high enough to be a roof, low enough to be hit from the street |
| `spawn_in_view(x: number, y: number, z: number): boolean` |  |
| `show_spawned_ped(ped: string)` | Peds made by _CREATE_PED can arrive hidden. Do not snap them from above: that can move a pedestrian inside a building back up to its roof. |
| `place_spawned_ped(ped: string, x: number, y: number, z: number): boolean` |  |
| `ped_on_spawn_level(ped: string, x: number, y: number, z: number): boolean` |  |
| `spawn_suspect(me: string, kind: any, place: any?, wait: boolean?): boolean` | wait: made at the place ahead of the officer's arrival; it stands there (V.pre) until V.use_pre_suspect |
| `update_spawn_suspect(me: string, dt: number)` |  |
| `snap_pre(me: string, force: boolean?)` | a waiting suspect was made 130 m away, where the ground is not loaded (2026-12-13: it hung in the air): it stays frozen, the collision at its spot is requested every tick, and once the officer is C.PRE_SNAP_M away it is put on the ground |
| `use_pre_suspect(me: string, kind: any): boolean` |  |
| `drop_pre_suspect()` | the call is over before the officer arrived: the waiting suspect goes away |
| `cancel_spawn_suspect()` | the job is dropped when the call goes away (end of duty, cancelled call) |

## `suspects/traffic.luau`

Finding a suspect in the traffic: the people and cars around a point, the best candidate, and the record (licence, priors, plate, what is in the car) that dispatch makes up for the driver. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `is_cycle(veh: string): boolean` |  |
| `nearby_peds(me: string): { string }` |  |
| `make_plate(): string` |  |
| `record_for(key: string, kind: any, is_car: boolean): any` |  |
| `add_prior(key: string, text: string)` | a ticket or an arrest of ours goes on that car's record |

## `suspects/types.luau`

VCPDFR: driver types on top of the mood (V.roll_mood) and the persona (talk.luau). A type only changes how a driver flees and gives up; drawing a gun or attacking stays in lib/vcpdfr/suspects/armed.luau. Only verified or already user-approved natives (the TASK_VEHICLE_DRIVE_TO_COORD of the flee code). Untested in game.

| Function | What it does |
| --- | --- |
| `roll_type(s: Stop)` |  |
| `type_pursuit(s: Stop)` |  |
| `type_reckless(s: Stop): boolean` |  |
| `type_cap(s: Stop, me: string, dt: number): number` | extra speed limit of a fleeing car (applied by V.flee_brake) |
| `type_drive(s: Stop, me: string, dt: number, v: number)` |  |
| `type_scared(s: Stop, d: number): boolean` | the coward gives up at the officer's first shot |
| `type_boxed_ok(s: Stop): boolean` | does a boxed-in car give up? |
| `type_stays_in(s: Stop): boolean` | the stubborn driver ignores "get out" while the car has no damage (cuffing still works) |
| `type_stopped(s: Stop, me: string, dt: number, d: number)` | every tick of a stopped car |

## `technique/api.luau`

VCPDFR: the door for other mods. They can read what the officer is doing, hear about it, and add calls of their own. vise.exports  vcpdfr.version, state, health, notify, setting, register_callout, remove_callout, request_callout, register_action, career, mdt, mdt_message vise.events   vcpdfr.action, vcpdfr.duty, vcpdfr.call, vcpdfr.stop, vcpdfr.arrest, vcpdfr.custody, vcpdfr.ready, vcpdfr.search, vcpdfr.evidence, vcpdfr.department, vcpdfr.mdt.report Everything is described with examples in docs/API.md; change both together. The number below grows when something is added, its first part when something old stops working. Functions called by another mod only note what to do: V.update_api does it on our own tick.

| Function | What it does |
| --- | --- |
| `update_api(dt: number)` |  |

## `technique/custom.luau`

VCPDFR: your own settings and modules. They live in scripts/lib/vcpdfr_custom/, which no update touches. settings.luau      other values for anything in the shared table C, and the list of your modules <module>.luau      code of your own, called with a kit: hooks into every function, radio rows, calls, ticks Described in docs/CUSTOMIZE.md; every setting with its default is in docs/reference/SETTINGS.md. Nothing here may stop the mod: a wrong value is left out, a hook that fails is taken out, both are written to vise.log.

| Function | What it does |
| --- | --- |
| `custom_rows(s: any, row: any): { any }` |  |
| `custom_action(i: any, me: string): string?` |  |
| `custom_ready(kit: any)` | --------------------------------------------------------------------- Start: called once when every module of the mod is loaded --------------------------------------------------------------------- |
| `custom_tick(me: string?, dt: number)` |  |

## `technique/measure.luau`

Messung (ohne Spielwirkung): Laufzeiten der Tick-Funktionen und Längen der Nearby-Listen. Die Zeilen gehen nur ins vise.log (nicht über den Befehlskanal des Plugins: der behält nur den letzten Befehl). Die Wrapper rufen die Originalfunktion unverändert auf; Fehler laufen wie vorher durch.

## `technique/native.luau`

VCPDFR: weapons, items and uniforms. weapons and items  VISE gives them (VISE::_GIVE_ITEM_TO_PED), no plugin of ours is needed vcpdfr_gear.asi    the three things VISE cannot do: a uniform on the player's own body, the SWAT parts on the Duke 556, and a weapon straight into the inventory of Jason or Lucia (plugins-source/vcpdfr_gear) The plugin is asked with events and answers each request once, with the same number (docs/PLUGINS.md). Without it the mod goes on: the uniform is not put on, the rifle keeps its standard parts. Log prefix: "native:".

| Function | What it does |
| --- | --- |
| `create_ped(model: string, x: number, y: number, z: number, heading: number, tracked: boolean?): (number, number?)` | VISE::_CREATE_PED. 1 = asked for, 0 = refused; the ped is found by its model afterwards. tracked (optional): also gives a request number for V.created_ped, nil on a VISE without it. |
| `created_ped(req: number, drop: boolean?): (string?, boolean)` | The ped of a tracked request (nil until it is there), and true once the request is over. drop = true gives the request up. VISE holds a place for each one until it is released. |
| `native_give(ped: string, id: string, opts: any?): boolean` | Put a weapon into a ped's inventory. Returns false if there is nothing to do. opts (all optional): fight = true -> the ped attacks `target` (default: the officer) for C.NATIVE_FIGHT_S seconds fit: "swap" (default) throws out what is in the weapon's carry class, "keep" only takes a free place. once armed; target = ped handle; on_done = function(has) called once the weapon is there (or the wait ran out). hold = true: the fight goes on until the target is down (no new order, no new weapon every few seconds). timeout = seconds to wait (default C.NATIVE_GIVE_TIMEOUT_S); with it the weapon is not taken in hand blindly. |
| `native_item(ped: string, item: number, qty: number?)` | A plain inventory item; takes a free place only. qty: counted items (consumables) only |
| `native_uniform(own: number, dst: number, src: number, pieces: string?)` |  |
| `uniform_ready(dt: number): boolean` | each tick while a uniform is being put together: true once it is decided. V.uniform_sure says whether it is in the copy |
| `native_arm(ped: string, id: string)` |  |
| `native_swat_kit(ped: string): boolean` |  |
| `native_cancel_swat()` |  |
| `native_has(ped: string, id: string): boolean` |  |
| `native_fighting(ped: string): boolean` | Experiment (user approved 2026-12-12): the armed ped attacks the officer for a few seconds. TASK_COMBAT_PED signature is unverified; V.ai switches group "combat" off on an error. true while this ped has a fight task from us (other code must not give it new orders: the partner's follow/cover tasks overwrote the combat task, 2026-12-12: in_combat=false after 2 s, the partner only drew the gun) |
| `block_controls()` |  |
| `closeup(id: string)` |  |
| `part_array(hash: number): buffer` | a script array: count at +0x08, stride at +0x10, items from +0x28 |
| `update_closeup(me: string, dt: number)` |  |
| `update_native(me: string, dt: number)` |  |

## `technique/plugin_world.luau`

VCPDFR: what Functions, World, Game, Ped, Vehicle and Blip of the plugin SDK do. Only functions of the game that the mod itself uses and has checked are behind them. Headings are degrees here, as in LSPDFR; the game counts in radians. The shapes are in sdk.luau, fibers and callouts in plugins.luau. Described in docs/PLUGIN-SDK.md. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `plugin_release(h: string)` |  |
| `plugin_record(e: any): any` | --------------------------------------------------------------------- Functions: who somebody is --------------------------------------------------------------------- the record behind a person or a car: the one of the stop, else the one the mod keeps for it |
| `plugin_in_use(e: any): boolean` | the mod is busy with it: a stop under way, a prisoner. The end of a callout leaves it alone |
| `plugin_stop(s: any): any` |  |
| `plugin_pursuit(s: any): any` |  |
| `tell(what: string, ...: any)` |  |

## `technique/plugins.luau`

VCPDFR: plugins of other authors, in the manner of LSPDFR. Each has a folder scripts/lib/vcpdfr_plugins/<Name>/ with a plugin.luau that returns SDK.Plugin{...}; vcpdfr_core lists the folders (plugins.rs), nobody has to register anywhere. fibers     code that waits runs in a tick routine of its own. VISE allows eight in all, three are kept for this: one for the callout under way, two for GameFiber.StartNew. More wait in line. callouts   a class in the list of dispatch. Offer, radio, police computer and HUD treat it like any other call. events     compared four times a second, or told by the module it happens in Whatever a plugin does wrong stays with the plugin: its error is written to vise.log with its name, the mod goes on. The shapes are in sdk.luau, what Functions, World and Ped do in plugin_world.luau. Described in docs/PLUGIN-SDK.md. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `plugin_job(): any return current end` |  |
| `plugin_fiber(slot: number)` | called every tick by a tick routine of its own: takes one job and stays with it until it is done |
| `end_callout()` | ends the callout of a plugin, from inside or because the player gives it up |
| `version_below(a: string, b: string): boolean` | "1.2" is below "1.10" |
| `update_plugins(dt: number)` |  |
| `stop_plugins()` |  |
| `health(): any` |  |

## `technique/resume.luau`

VCPDFR: the running work survives a script reload (every mod update used to throw the running stop away). The tick saves the stop, the prisoners, the partner and the call being driven to into storage "work" (writes made in on_unload are lost). On a reload the old version keeps the people (cleanup with reason "reload") and the new one takes them over on its first tick when the session stamp says "same game". Handles are 16 raw bytes; storage is JSON, so they are kept as hex. Every vise.storage.set writes the whole file and waits for the disk (8 ms on an idle NVMe drive, 150 to 500 ms while the game itself writes): only what changed is saved. Part of vcpdfr.luau; the main script calls the returned function once with the helpers it needs.

| Function | What it does |
| --- | --- |
| `stamp_session()` |  |
| `same_session(): boolean` | first tick: same game as the last stamp? |
| `hex(h: string): string` |  |
| `unhex(t: any): string?` |  |
| `kind_by_id(id: any): any` |  |
| `save_work()` |  |
| `save_work_tick(dt: number)` |  |
| `load_work(me: string)` |  |

## `technique/spawn.luau`

Animal filter (VISE 0.5.0 spawn interception): while on duty, animals do not spawn. One declarative C++ rule (block_model on "ped" with C.ANIMAL_MODELS), so no Luau runs per spawn. Off by default (F4 switch, storage "animal_filter"); the rule is removed when off duty or the switch goes off, and VISE removes it by itself on reload / unload. Animals already in the world stay.

| Function | What it does |
| --- | --- |
| `update_animal_filter(on_duty: boolean)` | called every tick; only does work when the wanted state changes |

## `technique/store.luau`

VCPDFR : la sauvegarde sans a-coups. vise.storage.set reecrit tout le fichier et fait attendre l'image : 8 ms sur un disque libre, 200 ms et plus quand le jeu sauvegarde en meme temps. Une prise de service ou une faute en faisait une dizaine dans la meme image. Ici les valeurs attendent en memoire, puis partent une par une. La lecture rend toujours la derniere valeur. A garder sur vise.storage : les commandes que les plugins lisent dans le fichier (native.luau, air_support.luau). Un seul exemplaire pour tout le mod : require rend la meme table partout.

## `technique/teleport.luau`

VCPDFR: the F4 page "VCPDFR: Places": saved positions and teleport to a station. "Save my position" writes x, y, z and the heading to storage "saved_places" and to the log ("position:"), so that a place can be used in the mod later. One menu entry per station you marked (the built-in one too). menu_bridge cannot remove entries, so the slots stay and an unused one reads "(no station)". Entries are added a couple per call (every one costs VM steps). The jump itself runs on the tick: coordinates of the station, the car if you sit in one, a short freeze while the game loads the ground (collision request) so nobody falls through the map.

| Function | What it does |
| --- | --- |
| `update_places(me: string)` |  |
| `tp_sync(dt: number)` | keeps the menu page in step with the station list; called from the tick once the main page exists |
| `jump(ent: string, x: number, y: number, z: number): boolean` | any place, for the military shuttle and landing; false when the plugin cannot do it now |
| `update_teleport(me: string, dt: number)` |  |
