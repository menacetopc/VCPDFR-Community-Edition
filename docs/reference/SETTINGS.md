<!-- Written by tools/build-reference.py. Change the code, then run it again. -->
# Settings

548 values you can change in `scripts/lib/vcpdfr_custom/settings.luau`, see [CUSTOMIZE.md](../CUSTOMIZE.md). Distances are in metres (`_M`), times in seconds (`_S`), angles in radians. Long numbers such as `0x...` are identifiers of the game: leave them alone. The descriptions are the comments of the code, partly in French.

## `vcpdfr.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `SEAT_FREE_NATIVE` | `"0x355B131B1FAD3E4E"` | The profile name VEHICLE::IS_VEHICLE_SEAT_FREE points at a different native (docs/natives-verified: "mislabeled", the real one is 0x355B131B1FAD3E4E, h,i32->b). Called by hash, because by name it gave nonsense and the... |
| `CALLOUT_MIN_S` | `20` | seconds between dispatch calls while free |
| `CALLOUT_MAX_S` | `50` |  |
| `CALLOUT_ACCEPT_S` | `20` | how long a dispatch call waits for you |
| `PULLOVER_RANGE_M` | `40` | how close you must be to pull a callout car over |
| `STATION_RADIUS_M` | `30` | duty toggle and booking radius around the station |
| `PURSUIT_SPEED` | `27.0` | metres per second a fleeing car tries to hold |
| `FLEE_SPEED` | `40.0` | speed the game itself hands to its flee mission |
| `STYLE_NORMAL` | `786603` | driving style: obey traffic |
| `STYLE_RUSHED` | `1074528293` | the old flee style (kept for a rollback): rushed, but it stops for the car ahead (flag 1) |
| `STYLE_FLEE` | `1074530860` | Flee style, more aggressive (user wish 2026-12-11, untested): no stop for vehicles, swerves around cars, empty cars and objects, may take the opposite lane (512), shortest path (2048), shortcuts (262144), changes lane... |
| `STYLE_URGENT` | `0xC023C` | our units with lights on (the same number as in plugins-source/vcpdfr_core/src/backup.rs): round cars, people and objects, oncoming lane, short cuts, lane changes; without the flags for "wait behind the car ahead" and... |
| `STYLE_SUSPECT` | `0x00100014` | suspect flight: the style of the game's own flee mission (Library Driving-calls.csv, dirtracermallrobbery) |
| `PURSUIT_LOST_M` | `450` | the suspect is lost beyond this distance... |
| `PURSUIT_LOST_S` | `12` | ...for this many seconds |
| `LOAD_IN_CAR_M` | `12` | a cuffed suspect gets in your car within this range |
| `COLOR_RED` | `0x333FC632` |  |
| `COLOR_YELLOW` | `0x96085F9C` |  |
| `COLOR_WHITE` | `0x41DD2EAF` |  |
| `BLIP_STYLE_WAYPOINT` | `0x85C4987B` | VISE 0.3.2's game_ui defaults to BLIP_STYLE_DEBUG_PINK, which makes a blip but draws nothing. The player waypoint style is the one the game draws. |
| `RANKS` | `{ { xp = 0, name = "Cadet" }, { xp = 250, name = "Officer I" }, { x...` |  |
| `FIRST_NAMES` | `{ "Marco", "Denise", "Tyrell", "Ashley", "Ramon", "Kayla", "Dwayne"...` |  |
| `LAST_NAMES` | `{ "Alvarez", "Boone", "Castillo", "Dupree", "Ellison", "Fuentes", "...` |  |
| `CONTRABAND` | `{ { text = "un sachet de pilules sans ordonnance", arrest = true },...` | contraband found in a search, and whether it alone justifies an arrest (open alcohol: C.OPEN_ALCOHOL, suspects/traffic.luau) |
| `TOAST_WRAP` | `58` | characters per line |
| `CONTROLS` | `{ shop_change = { "Enter", "A" }, shop_pay = { "Space", "X" }, shop...` | Controls as text: the controller chord while the pad is the device in use (V.pad), else the key. |
| `MAX_STATIONS` | `32` |  |
| `SAME_SPOT_M` | `40` | two stations closer than this are the same station |
| `BUILTIN_STATIONS` | `{  { builtin = "key_lento_pd", kind = "police", x = -2770.49, y = -...` | Stations that come with the mod, so every player has them from the start. Coordinates were taken in game (build 1.0.2.1) with "Add ... station here". |
| `SESSION_GAP_MS` | `60000` |  |
| `STAMP_EVERY_S` | `5` |  |
| `SCREEN_PRESETS` | `{ { w = 0, h = 0 }, { w = 1920, h = 1080 }, { w = 2560, h = 1440 },...` | The overlay draws in output pixels, but on LarpCity the game reports its own 3840x2160 render target, so icons landed 1.5x too far right and down. The player picks their resolution in the menu; 1 = trust the game. |
| `STATION_BLIP_SCALE` | `1.6` | bigger than the game's own markers, so ours stand out |
| `IMPOUNDS` | `{ { place = "Ambrosia", label = 0x6D169DCE, x = -2888.3, y = 4299.7...` | A blip's name must be one of the game's text labels. Each station borrows the label of the police impound lot nearest to it (impounds sit next to their stations) and VISE::_SET_TEXT_LABEL gives that label the station'... |
| `IMPOUND_MATCH_M` | `600` | a station takes the name of an impound this close |
| `BOOKED_XP` | `200` | you drove them in yourself (the transport van: 40) |
| `SELF_STOP` | `{ id = "self", title = "Controle routier", flee = 0.1, warrant = 0....` |  |
| `SPOT_M` | `45` | How the suspect reacts (2026-12-11, "the NPCs do nothing"): rolled per stop from the call's flee chance. flee_early: runs as soon as it sees police lights within C.SPOT_M, or at the pull-over flee_late : pulls over, t... |
| `FLOOR_IT_M` | `7` |  |
| `SWAT_CALLOUTS` | `{}` |  |
| `SHOT_WINDOW_S` | `4` | Lethal force (2026-12-11): a suspect or prisoner who dies within C.SHOT_WINDOW_S of the player firing (PED::IS_PED_SHOOTING, verified "h->b") and within C.SHOT_RANGE_M counts as shot by the player. Only a fleeing susp... |
| `SHOT_RANGE_M` | `120` |  |
| `SUSPEND_S` | `300` |  |
| `CALL_MIN_M` | `300` | Calls spread over the map (2026-12-11): dispatch names a real place (shop, gas station, bar, bank from the VISE POI catalog, lib/vcpdfr/missions/places) between C.CALL_MIN_M and C.CALL_MAX_M away. The player drives th... |
| `CALL_MAX_M` | `1500` |  |
| `CALL_ARRIVE_M` | `50` |  |
| `CALL_ARRIVE_FOOT_M` | `45` | calls on foot: the suspect is picked near the place itself |
| `CALL_PREPARE_SHOOTOUT_M` | `135` | prepare actors while the player is still driving toward the scene |
| `CALL_ARRIVE_SHOOTOUT_M` | `36` | last try when the ground around a scene is not yet available |
| `CALL_RESPOND_S` | `300` |  |
| `BLIP_YELLOW` | `0x96085F9C` |  |
| `ALT_SIREN` | `true` | Alt alone (tap and release without another key) = siren; see the tick below |
| `SEATS` | `{ 1, 2, 0 }` |  |
| `TALK_M` | `5` |  |
| `BOOK_AT_DOOR_M` | `8` | prisoner this close to the station point = booked |
| `ESCORT_MAX_S` | `60` | booked anyway after this long at the station |
| `STAGE_TEXT` | `{ locate = "Rejoignez le repere rouge et faites ranger le vehicule"...` |  |
| `TALK_KEY_M` | `8` | standing next to the vehicle or its driver |
| `STAGE_NEXT` | `{ locate = "Rejoignez le repere rouge et faites ranger le vehicule"...` |  |
| `MOD_VERSION` | `"1.0.0"` | as in mods.json |
| `YIELD_ON` | `not C.YIELD_ON` |  |
| `SUSPECT_OWN` | `not C.SUSPECT_OWN` |  |
| `UI_WAIT_S` | `10` | the game must be on screen this long before the UI kit loads its pictures |
| `UI_AWAY_S` | `2` | a black screen or no player this long: maybe a save is loading, nothing draws until it is over |
| `UI_LOAD_S` | `8` | longer than the game's own fades (hospital, fast trip), or a new character: it was a load, wait again |

## `affichage/hud.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `HUD_RED` | `{ 255, 110, 110, 1 }` | --------------------------------------------------------------------------- Patrol HUD: the patrol computer top right, messages bottom centre: the newest message. Drawn by the UI kit on the tick (V.kit_hud), in the ga... |
| `HUD_SOFT` | `{ 230, 234, 242, 1 }` | second-level text: near white, readable over bright sky |
| `HUD_CHIP_BLUE` | `{ 47, 95, 208, 1 }` |  |
| `PAD_ICON` | `{ LB = "btn_lb", RB = "btn_rb", L3 = "btn_l3", R3 = "btn_r3", View ...` |  |
| `G_D` | `{ 8, 20, 32, 0.78 }` | --------------------------------------------------------------------------- The patrol computer (design C, user pick 2026-12-12): one card top right with the duty header, the call, the buttons, and the radar while dri... |
| `G_INK` | `{ 8, 20, 32, 1 }` |  |
| `G_S` | `{ 32, 51, 67, 1 }` |  |
| `G_T` | `{ 54, 75, 96, 1 }` |  |
| `G_M` | `{ 182, 199, 214, 1 }` |  |
| `G_W` | `{ 246, 250, 255, 1 }` |  |
| `G_C` | `{ 126, 223, 236, 1 }` | cyan of the radio |
| `G_P` | `{ 14, 104, 255, 1 }` | the picked card or row: blue of the HUD blades, white words |
| `G_H` | `{ 255, 192, 103, 1 }` |  |
| `UI_PANEL` | `C.G_D` |  |
| `UI_CARD` | `C.G_D` |  |
| `UI_STRIP` | `C.G_S` |  |
| `UI_LINE` | `C.G_T` |  |
| `UI_BLUE` | `C.G_C` | accent of a card (idle / info) |
| `UI_RED` | `{ 179, 38, 30, 1 }` | card_box turns it into the amber warning accent; dark red text on a pink row |
| `UI_HOT` | `C.G_H` | warning text |
| `UI_SOFT` | `C.G_W` |  |
| `UI_DIM` | `C.G_M` |  |
| `UI_INK` | `C.G_INK` |  |
| `HUD_CHIP_BLUE` | `C.G_T` |  |
| `UNIT_W` | `404` |  |
| `UNIT_PIECES` | `350` | the game draws ~360 pieces a frame, the rest is dropped |
| `UNIT_STATUS_S` | `6` | the next step is shown this long after it changed, then the place / the tag |
| `UNIT_XP_S` | `6` | XP, pay and reputation show this long after a change |
| `MARKER_NEAR_M` | `150` | full size up to here (metres) |
| `MARKER_FAR_M` | `300` | smallest from here on |
| `MARKER_MIN` | `0.5` |  |

## `affichage/hud_unit.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `HUD_QUIET_S` | `12` | nothing new for this long on patrol: the blade slides away |
| `HUD_XP_S` | `6` |  |
| `HUD_FLASH_HZ` | `2.4` | one LED never flashes faster (photosensitivity: 3 a second is the limit) |

## `affichage/markers.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `ICON_MAX_M` | `100` | icons show up to this far away (only near the station) |
| `ICON_MIN_M` | `6` | and hide when you stand at the station (the prompt is there) |
| `PATROL_CARS` | `{ "0xAB8A9425D879B1C4", "0xE72C86983FEF4C16" }` | vise-validate: model-hash |
| `NOT_PATROL_CAR` | `"0x6D2E53BDC0867BE1"` | vise-validate: model-hash; our transport Burrito: its officer must not teach it |
| `NEWS_S` | `15` | Dispatch talks during a chase: every C.NEWS_S the suspect's heading, area and speed (from its own movement since the last update). |
| `COMPASS` | `{ "l'est", "le nord-est", "le nord", "le nord-ouest", "l'ouest", "l...` |  |

## `affichage/menu.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `SUSPECT_OWN` | `on` |  |

## `affichage/reperes.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `PLACE_SHOW_M` | `500` |  |
| `PLACE_HIDE_M` | `550` | a little further, so a marker does not blink at the limit |
| `MAP_OPEN_S` | `1.5` | the menu has this long to open after the button |
| `MAP_GAP_S` | `0.4` | no tick for this long: the game was stopped |
| `MAP_CONTROLS` | `{ 0xD82E0BD2, 0x4A903C11, 0xE31C6A41 }` | joaat: INPUT_FRONTEND_PAUSE, _ALTERNATE, INPUT_MAP |

## `affichage/roue.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `WHEEL_HINT_X` | `420` | from the middle of the screen to the hint (the screen is 1080 high); larger = further right |
| `WHEEL_HINT_Y` | `0` | below the middle of the screen; negative = higher |
| `WHEEL_HINT_S` | `0.12` | a short tap shows nothing |
| `WHEEL_FADE_S` | `0.12` |  |
| `WHEEL_KEY` | `"TAB"` | the game's own key for the wheel; change it here if you changed it in the game |

## `affichage/screens.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `REPORT_OPEN_S` | `30` | the shift report closes by itself after this long |
| `REPORT_DRIVE_S` | `12` | at the wheel it is only shown, the controls stay with the player |
| `CONTROL_ROWS` | `{ { "RADIO DE SERVICE" }, { "Ouvrir la radio", "radio" }, { "EN SER...` | --------------------------------------------------------------------- Controls: every button of the mod, for the device in use --------------------------------------------------------------------- |

## `carriere/career.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `REP_START` | `50` |  |
| `REP_WARN` | `30` |  |
| `REP_SUSPEND` | `10` |  |
| `REP_GOOD` | `75` |  |
| `REP` | `{ arrest_ok = 3, arrest_bad = -8, ticket_ok = 2, ticket_weak = 1, t...` |  |

## `carriere/departments.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `OFFICER_NAME` | `"Jason Duval"` |  |
| `ZONES_ON` | `true` | false: calls everywhere, whatever the department |
| `ZONE_WAIT_S` | `6` | outside for this long before dispatch says so |
| `SWAT_RANK` | `"Sergeant"` | SWAT duty from this rank on, in the department being played. A name of C.RANKS; "Cadet": for everybody |
| `CONFIRM_S` | `12` | a reset has to be confirmed within this time |
| `DEPARTMENTS` | `{ { id = "vice_city", name = "Vice City Police Department", short =...` | station: C.BUILTIN_STATIONS (vcpdfr.luau). The uniforms name their department themselves: C.UNIFORMS (uniform.luau) |

## `carriere/locker.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `PAY_START` | `750` | duty pay on a fresh save |
| `PAY_PER_XP` | `1.5` | dollars for each XP earned |
| `CAR_MARK_S` | `120` | the marker on your patrol car stays this long |
| `BOOSTS` | `{ 0x11B52F05, 0x3ADCAB33 }` | Adrenaline, Painkillers |
| `ITEM_GAP_S` | `1.0` | one item after the other: each is a task of the game |
| `VEST_ITEM` | `{ m = 0x63EEBFA8, f = 0xAA9DECEF }` | The game's own Body Armor (Black) for Jason / Lucia (Kerosene wardrobe catalog). The VISE wardrobe add was refused, so the plugin gives it like any item (stays in the save, user agreed 2026-12-17). |
| `REPAIR_M` | `60` | Repair: the nearest police car within C.REPAIR_M that nobody else drives. VEHICLE::SET_VEHICLE_FIXED "h->" (verified, vise-menu trainer). The player's last car comes first; it is always repaired (dents do not show in ... |
| `QUICK_REPAIR_PRICE` | `100` |  |
| `FUEL_PRICE` | `25` | every tick on duty --------------------------------------------------------------------- Refuel: the game's pump does not take police cars (seen 2026-12-11). At a gas station (V.places kind "gas" within C.FUEL_PLACE_M... |
| `FUEL_PLACE_M` | `45` |  |
| `FUEL_CAR_M` | `7` |  |
| `LOCKER` | `{ { id = "armour", text = "Gilet pare-balles", price = 150, info = ...` | --------------------------------------------------------------------- The menu --------------------------------------------------------------------- |
| `ARMORY` | `{ { id = "pistol", text = "Klose K17", slot = "side", rank = 1, pri...` | order = card order of the design (sidearm, taser, long guns, melee); id = picture name |
| `FLASHLIGHT` | `true` | handed out at the start of every shift, free |
| `LOADOUT_SETTLE_S` | `2.0` | quiet time after a pick or a body switch |
| `LOADOUT_CLEAR_S` | `1.0` | between taking the old weapons and giving the new ones |

## `carriere/modify.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `WEAPON_MODS` | `{ pistol = { slots = { muzzle(P("suppressor", "Silencieux", 150, 0x...` |  |

## `carriere/officer.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `PED_TYPE_VARIANTS` | `{ 6, -1 }` | GET_CLOSEST_PED's last argument is most likely the ped type filter (as in earlier games: -1 any, 6 cop), not a bool; passing false (0) asked for player types only. We try the cop type, then any type, and log what each... |
| `COP_GROUP` | `vise.joaat("COP")` |  |
| `DEFAULT_PED_FLAGS` | `{ true, false, false, false, true }` | "10001": found 7 people in game; "11010" found only the player |

## `carriere/prosecutor.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `CASE_NEED` | `{ 1, 2, 3 }` | pieces of evidence for charges, never more than the case has to offer |
| `CASE_BONUS` | `{ 40, 120, 260 }` | experience, the pay follows |
| `CASE_PARTIAL` | `0.5` | of it when something is missing |
| `CASE_SEVERITY` | `{ pistol = 3, shotgun = 3, cocaine = 2, meth = 2, deal = 2, electro...` | what somebody had on them, by picture (controles/items.luau) |

## `carriere/uniform.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `UNIFORMS` | `{ { name = "Key Lento Patrol", dept = "key_lento", m = "0x48FA43A30...` | the department uniforms of the locker: the officer model per sex (kit_asset in Library\library\Uniform-items.csv) dept: whose uniform it is (carriere/departments.luau), the first one of a department is its standard un... |
| `SHOP` | `{ { id = "full", text = "Tenue complete", info = "Les tenues de vot...` | Uniform shop rows. slots = the game's item categories (VcpdfrGear kCategories), optional = can be left off |
| `UNIFORM_RETRY_S` | `15` |  |
| `OUTFIT_LOAD_GIVE_UP_S` | `6` |  |
| `FETCH_DRESS_S` | `1.0` | a spawned officer needs a moment before he is dressed |
| `FETCH_GIVE_UP_S` | `6` |  |
| `PLAYER_GROUP` | `0x6F0783F5` | On duty the player joins the police relationship group (COP): officers aimed at the player for a drawn gun even with SET_POLICE_IGNORE_PLAYER, which only covers the wanted system (seen 2026-12-11). Off duty the old gr... |
| `PROFILE_S` | `1` | The game's Criminal Profile (-100 Psycho .. +10 Professional, kept in the story save, per character) takes the suspects shot on duty for civilians. On duty it cannot go down; off duty the game counts as always. Signat... |
| `GATE` | `{ door = "0xE9ED5E30D6A454D7", x = -2684.6, y = -3561.5, open_m = 2...` | vise-validate: model-hash (a door id) |

## `commandes/controls.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `KEYBIND_DEFAULTS` | `{ radio = "F6", duty = "Alt+P", accept = "Alt+Y", decline = "Alt+N"...` |  |
| `CHORD_KEYS` | `{ "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", ...` |  |
| `RADIO_PADS` | `{ { id = "down", label = "LB + D-pad Down", button = "DPAD_DOWN" },...` | the controller buttons of the radio: LB held, then one of these |
| `CHORD_TOGETHER_S` | `0.25` | Pressed together, the second button often lands a few ticks before LB: that counts as well. |

## `commandes/device.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `PAD_AFTER_KEY_S` | `0.3` | a keyboard-to-pad mapper can echo a key as a pad press that outlasts it (as the UI kit's KEY_GRACE) |

## `commandes/partage.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `RADIO_KEY_BLOCK` | `{ 0x4CF871D0, 0x0F39B3D4, 0x972F8D1E, 0xE8342FF2, 0x580C4473 }` | the game's actions behind the arrow keys: phone, radar mode, character wheel, multiplayer info, HUD special |
| `MENU_RELEASE_S` | `0.6` | the closing press must not reach the game; longer than that is a stuck button |
| `CAR_REACH_M` | `4.5` | from the middle of the car: its doors and its trunk |
| `CAR_REACH_OUT_M` | `5.5` |  |
| `PROMPT_FIRST_M` | `2` | right at the prompt it stays, car or not |
| `PAUSE_CONTROLS` | `{ 0xD82E0BD2, 0x4A903C11 }` | joaat: INPUT_FRONTEND_PAUSE, _ALTERNATE |
| `MOUSE_ACTIONS` | `{ accept = { 1, "RETURN", "A" }, back = { 2, "BACK", "B" } }` | mouse button, then the real key and button |

## `controles/bord_de_route.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `PULL_ASIDE_RIGHT_M` | `4.0` | how far right of its lane a stopped car parks when the road edge is unknown |
| `PULL_HALF_CAR_M` | `1.1` | the middle of the parked car stays this far inside the road edge |
| `PULL_EDGE_SHORT_M` | `1.5` | known road edge: this much short of it still counts as pulled over |
| `PULL_SHOULDER_M` | `2.5` | no kerb: at most this far past the edge of the lanes |
| `PULL_KERB_M` | `0.07` | ground that rises or drops this much within half a metre is a kerb |
| `PULL_STOP_SHORT_M` | `2.5` | the drive task stops this much before its target |
| `PULL_TIME_S` | `12` | longer than this and the car is halted where it is |
| `PULL_NEAR_M` | `4.0` | this close to the target counts as arrived |
| `PULL_OK_RIGHT_M` | `2.0` | less than this to the right = still in the lane, steer once more |

## `controles/checks.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `GAME_YEAR` | `2026` |  |
| `UI_GLASS` | `true` | --------------------------------------------------------------------------- Glass design (V3, 2026-12-14, design/glass/02-05/Design.md): tokens RGBA 0-255 with the alpha as 0..1 for the kit. The mock-up is absolute 25... |
| `QUESTIONS` | `{ "Sais-tu pourquoi je t'ai arrete ?", "Ou vas-tu ?", "As-tu bu ce ...` |  |

## `controles/command.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `AIM_RANGE_M` | `25` |  |
| `AIM_DOT` | `0.9` | cos of about 25 degrees |
| `ARREST_M` | `3.0` | this close to a person on foot the order button arrests (off again 0.5 m further) |
| `AIM_HOLD_S` | `0.4` | aiming this long counts as a threat |
| `AIM_LOSE_S` | `6` | the threat lasts this long after the gun comes down |
| `HANDS_MS` | `10000` |  |
| `HANDS_DICT_M` | `0x4E8AA0C8` | surrender clips on foot (dictionaries and clips as in github.com/ItsMK1/florinida-fr) |
| `HANDS_DICT_F` | `0x9B529090` |  |
| `HANDS_INTRO` | `0xDA8F5F53` |  |
| `HANDS_IDLE` | `0x4C633D07` |  |
| `HANDS_INTRO_S` | `2.667` |  |
| `HANDS_LOAD_S` | `2.2` |  |
| `EXIT_SETTLE_S` | `2.5` | the person gets out and stands |
| `ARREST_NEAR_WAIT_S` | `15` | the pair clip waits this long for the officer to step up |
| `ARREST_STEP_M` | `1.8` | the officer steps up this close first, so nobody is moved far for the clips |
| `ARREST_ANIM_S` | `6.2` | stand_arrest_v1 (6.03 s) and its own blend out |
| `ARREST_LOAD_S` | `3` |  |
| `ARREST_HOLSTER_S` | `0.5` |  |
| `ARREST_DICT` | `0xF89EC4E3` | gameplay@grapple@unarmed@arrest@combat |
| `ARREST_VIC` | `0x9BD7A810` | stand_arrest_v1_vic |
| `ARREST_ATT` | `0x70DE28AD` | stand_arrest_v1_att |
| `ARREST_SIDE` | `-0.16349` | stand_arrest_v1 starts both from one layout: the person this far right / ahead of the officer, turned by this angle (radians, like every heading of the game; values from github.com/ItsMK1/florinida-fr) |
| `ARREST_AHEAD` | `0.16430` |  |
| `ARREST_TURN` | `math.rad(91.38)` |  |
| `ARREST_MISS_M` | `0.04` | further off the layout than this: placed again |
| `ARREST_MISS_RAD` | `0.12` | further off the layout than this: placed again |
| `ARREST_PLACE_TRIES` | `4` |  |
| `ARREST_MAX_STEP_Z` | `0.35` | stairs, kerbs: the clips need both on one level |
| `ARREST_CLEAR_M` | `0.75` | the two bodies no longer touch from here on |
| `ARREST_BLOCK` | `{ 0x4D8FB4C1, 0xFDA83190, 0x8FFC75D6, 0xD9D0E1C0, 0x07CE1E61, 0xF84...` | what would replace the officer's clip: move, sprint, jump, attack, aim, reload, enter, duck, melee (light, heavy). The camera and the pause menu stay free. |
| `UNARMED` | `0xA2719263` |  |
| `BONE_R` | `0xB35ABA83` | SKEL_R_Hand, SKEL_L_Hand |
| `BONE_L` | `0xA49BBD43` | SKEL_R_Hand, SKEL_L_Hand |
| `CUFF_MODEL` | `"prop_am_ped_handcuffs_01a"` |  |
| `CUFF_WAIT_S` | `1.5` | the hands are behind the back by then |
| `COMMANDS` | `{ { text = "Police ! Montrez vos mains !", clip = "j_cmd_hands", la...` |  |
| `HANDS_CHANCE` | `{ panicked = 0.95, polite = 0.85, tired = 0.8, chatty = 0.8, drunk ...` | the chance a person raises their hands when a gun is pointed at them, by personality |

## `controles/downed.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `PRONE_DICT` | `0x5CC66499` | gameplay@grapple@unarmed@arrest_pt2@combat |
| `PRONE_ATT` | `0x25C329D9` | prone_arrest_v2, 11.33 s |
| `PRONE_VIC` | `0x746CDC7D` | prone_arrest_v2, 11.33 s |
| `PRONE_MS` | `11333` |  |
| `PRONE_SIDE` | `-0.32696` | the person this far right / ahead of the officer, turned by this angle |
| `PRONE_AHEAD` | `0.38425` |  |
| `PRONE_TURN` | `math.rad(-42.0)` |  |
| `PRONE_FREE_S` | `6.3` | the officer stands again from 6.0 s on |
| `PRONE_HOLD_S` | `9.0` | the hands have been behind the back since 3 s; from here on the pose is held |
| `PRONE_LOAD_S` | `3` |  |
| `PRONE_PLACE_TRIES` | `4` |  |
| `WAKE_AGAIN_S` | `0.5` |  |
| `WAKE_TRIES` | `4` |  |
| `BONE_HEAD` | `0x34C53E77` |  |
| `BONE_PELVIS` | `0x8133DE19` |  |
| `SECURED_LEFT_M` | `250` | left behind further away than this |
| `PATIENT_M` | `60` | an ambulance called this close comes for the person |

## `controles/escort.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `ESCORT_HOLD` | `true` | false: prisoners only follow |
| `ESCORT_REACH_M` | `2.6` | the arm is taken from this close |
| `ESCORT_X` | `0.61` | the prisoner in the officer's frame: right, ahead. Measured together with ESCORT_PHASE |
| `ESCORT_Y` | `0.50` | the prisoner in the officer's frame: right, ahead. Measured together with ESCORT_PHASE |
| `ESCORT_PHASE` | `0.4641` | the frame of the arrest clip with the hand on the elbow |
| `ESCORT_BLEND_S` | `0.35` |  |
| `ESCORT_AGAIN_S` | `1.5` | after a wall |
| `ESCORT_LOAD_S` | `6` |  |

## `controles/evidence.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `EVIDENCE_MODELS` | `{ "prop_am_con_bag_player_rucksack_01a", "prop_am_con_bag_player_du...` | the first the game knows |
| `EVIDENCE_WORK_S` | `1.8` | at the trunk |
| `EVIDENCE_DOOR_M` | `6` | hand it in this close to the station |
| `EVIDENCE_LOST_REP` | `-4` |  |
| `TRUNK_DOOR` | `5` |  |

## `controles/interactions.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `SEARCH_ORDER` | `{ "driver", "passenger", "rear", "trunk" }` | Physical searches are completed one compartment at a time; the result is only recorded when the officer stays next to the vehicle during the search. |
| `SEARCH_AREAS` | `{ driver = "Siege conducteur", passenger = "Siege passager", rear =...` |  |

## `controles/readiness.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `HOLSTER_DICT` | `0x587B440D` | the game's officer waiting with a hand on the gun |
| `HOLSTER_CLIP` | `0x71C21326` | the game's officer waiting with a hand on the gun |
| `HOLSTER_MAX_SPEED` | `2.8` | faster than a walk: the hand comes off |
| `HOLSTER_SEEN_M` | `12` |  |
| `HOLSTER_SEEN_S` | `1.2` | this long near somebody before they react |
| `HOLSTER_FREE` | `2` | harmless people per shift it may be shown to without a complaint |
| `HOLSTER_REP` | `-1` |  |
| `HOLSTER_GIVE_UP` | `0.5` | an armed person gives up this often, else they draw |
| `HOLSTER_CALM` | `{ polite = 0.95, chatty = 0.9, tired = 0.9, annoyed = 0.7, drunk = ...` | how often a person becomes cooperative, by personality |
| `LAMP_M` | `3.4` | from the middle of the car |
| `LAMP_S` | `1.2` | this long at one window |
| `LAMP_FROM_H` | `20` |  |
| `LAMP_TO_H` | `6` |  |
| `LAMP_OPEN` | `0.65` | what is in the car lies open this often |

## `controles/search.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `SEARCH_BODY_M` | `2.4` |  |
| `SEARCH_LEAVE_M` | `4.0` | further away the search of a body ends |
| `SEARCH_LOOK_S` | `0.25` | how often a body is looked for |
| `FINDS_START_S` | `0.4` | until the first find, then per find |
| `FINDS_ITEM_S` | `0.75` | until the first find, then per find |
| `FINDS_KEEP_S` | `9` | the finds stay on the screen after the search |
| `BODY` | `{ id = "self", title = "Fouille", on_foot = true, warrant = 0.15, c...` |  |
| `LOOT_CONTROLS` | `{ 0x41AC83D1, 0x399C6619, 0x27D1C284, 0xB99A093F, 0xC23D7B9E, 0xFF8...` | The game's own looting. Its actions are named by joaat like the others we use (INPUT_ENTER is 0xCEFD9220): INPUT_LOOT, LOOT2, LOOT3, LOOT_ALL, LOOT_AMMO, LOOT_ALIVE_COMPONENT |
| `LOOT_SHARED` | `{ 0xCEFD9220, 0xB73BCA77, 0xD51B784F }` | What else sits on Y: INPUT_ENTER, INPUT_CONTEXT, INPUT_CONTEXT_Y. Only taken away next to a body. |
| `SEARCH_SCENARIO` | `0xA23C560A` | the officer rummages, as at a car |

## `controles/talk.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `PERSONAS` | `{ polite = { pre = { "", "", "Bien sur, officier. ", "Oui monsieur....` | --------------------------------------------------------------------- Personalities --------------------------------------------------------------------- |
| `QUESTIONS` | `{ "Sais-tu pourquoi je t'ai arrete ?", "Ou vas-tu ?", "As-tu bu ce ...` | --------------------------------------------------------------------- Car stops --------------------------------------------------------------------- |
| `FOOT_QUESTIONS` | `{ "Que fais-tu ici ?", "As-tu bu ?", "Avez-vous pris quelque chose ...` | --------------------------------------------------------------------- People on foot --------------------------------------------------------------------- |

## `garage/shop.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `SHOP_PAINT_SLOT` | `0xFDB508CB` | PAINT1 |
| `SHOP_PART_PRICE` | `50` |  |
| `SHOP_PAINT_PRICE` | `400` |  |
| `SHOP_ROWS` | `{ { id = "full", name = "FULL POLICE LOOK", slots = {}, view = { 5....` | view: camera place relative to the car (forward, right, up, metres) extra: not part of the full police look; keep: always one of the choices, never taken off |
| `SHOP_LIGHT_SETS` | `"7E6C0562 5603AC09 17D1D9DD 82972784 62B94DC3 870403EA"` | The six light sets a roof bar works with, for every model with a list in perso.luau (same parts on all of them) |
| `SHOP_BLUE_SET` | `0x870403EA` | blue only, Leonida Highway Patrol |
| `SHOP_PAINT_ORDER` | `{}` | what the Montagne patrol car carries: lets a part come back that was taken off before the shop knew it |
| `SHOP_SEED` | `{ D879B1C4 = { [0x3B15E7E2] = 0xB7EC0DD7, [0x216993EA] = 0x7CE5ED10...` |  |
| `SHOP_FIX` | `{ D879B1C4 = { [0xD628C6AD] = 0x009A9996 }, ["2349C98F"] = { [0x805...` | Parts that differ on street cars of the same model: always use the one seen in game. The Montagne the kit was learned from carries another interior item (AE17F492) in the cage slot. Police livery of the other shop car... |
| `SHOP_LIVERY_SLOT` | `0x805D8F10` | Every livery part of the model in the Florinida Research Library (names unknown; police ones first). The livery row steps through them. |
| `SHOP_LIVERIES` | `{ D879B1C4 = "95751F71 66413F71 43D8DA44 71EB6445 6F1A2174 9F9301AD...` |  |
| `SHOP_LIVERY_SLOTS` | `{ ["3405B7E9"] = 0xDDB76582 }` | entry 1 is the factory "Enforcer Coquette" one |
| `SHOP_DRESS_PER_TICK` | `3` | (2026-12-14: 5 and shorter waits tried, lights of the shop SUV dead afterwards, back to 3; was 2, 2026-12-13: loading took too long) every change rebuilds a piece of the car: spread them out (6 made a hitch, 2026-12-12) |
| `SHOP_PAINT_LAYERS` | `{ [0xFDB508CB] = true, [0xC22B0BD3] = true, [0x1FD596CB] = true, [0...` |  |
| `SHOP_CHECK_S` | `0.5` | --------------------------------------------------------------------- The shop on one car --------------------------------------------------------------------- |
| `SHOP_PUT_S` | `0.25` | The panel changes at once, the car a moment later: the game takes one change per slot at a time, a second one while the first still waits is lost and leaves the slot locked. |

## `garage/showroom.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `SHOW_CAM_HASH` | `0x19286A9` | joaat("DEFAULT_SCRIPTED_CAMERA") |
| `SHOP_DOOR` | `nil :: any` | The fixed place: { x, y, z, h }, h in RADIANS, the way the cars look. F4 page Places, "Placer le garage ici" saves your own, which comes first. C.SHOP_DOOR { x, y, z } only if the prompt has to be somewhere else. |
| `SHOP_SPOTS` | `{ { x = -2744.37, y = -6239.94, z = 4.07, h = -2.306 }, { x = -6256...` |  |
| `SHOP_OWN_M` | `25` | your own patrol car within this distance of the place is the car on show |
| `SHOP_PROMPT_M` | `40` | the prompt at the door exists within this distance |
| `SHOP_CLEAR_M` | `3.5` | nothing else may stand this close to the car spot |
| `SHOP_LOAD_S` | `10` | a car that is not there after this long will not come |
| `SHOP_CARS` | `{ D879B1C4 = { name = "VAPID MONTAGNE", price = 750, xp = 500 }, ["...` | short model -> offer; a model that is not listed gets the next free step of C.SHOP_OTHER |
| `SHOP_CATEGORIES` | `{ "Tous", "Police", "Lowriders", "Sportives", "Muscle cars", "SUV e...` | Ground police variants from VISE's 1.0.2.1 vehicle_catalog.hpp. A model owns all of its variants. |
| `SHOP_PRESETS` | `{ ["0xBF0A70C52349C98F"] = { name = "Vapid Stanier G2 Police", cate...` |  |
| `SHOP_OTHER` | `{ { price = 800, xp = 750 }, { price = 1200, xp = 1500 }, { price =...` |  |
| `SHOW_INPUT_DELAY_S` | `0.7` | the A press that picked the menu row must not buy |
| `SHOP_STASH_M` | `80` |  |

## `gyrophares/lights.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `LIGHTS_KEEP_M` | `250` |  |
| `WHEEL_BACK_M` | `3.5` | The game darkens the light bar when the driver gets out, and while nobody sits at the wheel it ignores every switch (2026-12-11: SET_VEHICLE_SIREN "off -> car says true"; SET_SIREN_WITH_NO_DRIVER and SET_SIREN_BYPASS_... |
| `GHOST_MODEL` | `"0x48FA43A3052A9F80"` | vise-validate: model-hash; s_m_x_kl_policedispatch_00 (Key Lento officer) |
| `GHOST_SPAWN_M` | `6` | player at least this far from the car |
| `GHOST_WAIT_S` | `6` | give up looking for the spawned ped after this |
| `GHOST_TRIES` | `3` | spawns per exit from the car |
| `DOUBLE_TAP_S` | `0.35` | L3 in a car: once = lights only (or all off), twice = lights + siren. On foot L3 stays the game's. |

## `gyrophares/yield.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `YIELD_ON` | `vise.storage.get("yield_traffic") ~= false` |  |
| `YIELD_CHECK_S` | `0.3` |  |

## `missions/crime_scene.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `TRACE_REACH_M` | `1.7` |  |
| `TRACE_SEE_M` | `35` | the markers show up to here |
| `TRACE_LEAVE_M` | `130` | further away: left to forensics |
| `TRACE_WORK_S` | `1.6` |  |
| `TRACE_GUNS` | `3` | at most |
| `TRACE_CASINGS` | `3` | at most |
| `PHOTO_S` | `1.4` |  |
| `PHOTO_FLASH_S` | `0.75` | the flash comes this long after raising the camera |

## `missions/radar.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `RADAR_RANGE_M` | `70` |  |
| `RADAR_LANE_M` | `2.8` |  |
| `EVENT_MIN_S` | `180` | (was 50-120 s, 2026-12-14: events came too often) |
| `EVENT_MAX_S` | `360` |  |
| `EVENT_LIFE_S` | `70` |  |
| `EVENT_GONE_M` | `180` |  |
| `EVENTS` | `{ { id = "redlight", text = "A car is running red lights ahead.", s...` | --------------------------------------------------------------------------- random events --------------------------------------------------------------------------- |

## `missions/scene.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `SCENE_TALK_M` | `4.5` | walk this close to a driver and the stop key talks |
| `SCENE_MAX_S` | `900` | a scene nobody clears is reassigned after this |
| `SCENE_ABANDON_M` | `350` |  |
| `SCENE_TOW_DELAY_S` | `30` |  |
| `SCENE_EMS_DELAY_S` | `20` |  |
| `SCENE_TOW_WORK_S` | `7` |  |
| `SCENE_EMS_WORK_S` | `15` |  |
| `EMS_CARE_S` | `7` | the medic beside somebody on the ground |
| `SCENE_FINE` | `350` |  |
| `VAN_DELAY_S` | `2` |  |
| `VAN_MIN_M` | `80` | the transport starts this far away and drives up |
| `VAN_WANT_M` | `110` | the transport starts this far away and drives up |
| `VAN_MAX_M` | `180` | the transport starts this far away and drives up |
| `VAN_BOARD_S` | `15` | a walk or boarding step that takes longer is forced |
| `VAN_SEAT` | `1` | rear seat of the ambulance; the van is asked which seats it has |
| `VAN_ENTER_S` | `8` | getting in by themselves may take this long, then they are seated |
| `VAN_STILL_S` | `20` | standing this long on the way: the officer goes the rest on foot |
| `VAN_STILL_M` | `80` |  |
| `VAN_LATE_S` | `75` | still not there: it is put on the road next to the prisoner |
| `VAN_MODEL` | `"0x6D2E53BDC0867BE1"` | vise-validate: model-hash; '98 Declasse Burrito |
| `VAN_PARTS` | `{ { 0xFDB508CB, 0xBF536A49 }, { 0x3F7F3587, 0x5264ED3A }, { 0xD4186...` | Library Vehicle-options.csv: factory configuration 67 of the Burrito (police livery), slot and part first: white base paint (PAINT1; item read from a car in game), else the game picks a colour |
| `EMS_MODEL` | `"0x3B0670BEA7102573"` | vise-validate: model-hash |
| `TOW_MODEL` | `"0xA8E5B3B75595F855"` | vise-validate: model-hash; Rubble tow truck |
| `MEDIC_PED` | `"0x7462BBDCEB2B8C3B"` | vise-validate: model-hash; s_m_x_aa_medicalstaff_00 |
| `TOW_PED` | `"0x4A2710A23AF0756A"` | vise-validate: model-hash; s_m_x_aa_towtruckdriver_00 (vise-menu ped catalog) |
| `SCENE_BLAME` | `{ "He braked out of nowhere!", "The light was green for me, I swear...` | --------------------------------------------------------------------- The scene --------------------------------------------------------------------- |

## `radio/central.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `PLATE_WAIT_S` | `3.5` | the officer reads the plate, dispatch answers |
| `PLATE_KEEP` | `8` |  |
| `PLATE_STOLEN` | `0.07` |  |
| `BOLO_LIFE_S` | `420` | --------------------------------------------------------------------------- Wanted car --------------------------------------------------------------------------- |
| `BOLO_LOST_M` | `900` |  |
| `BOLO_BLUR_M` | `35` |  |
| `BOLO_NEWS_S` | `12` |  |
| `BOLO_SPOT_M` | `45` |  |
| `BOLO_XP` | `60` |  |
| `ORDERS_ALL_XP` | `100` |  |
| `DISTRESS_WAIT_S` | `180` | --------------------------------------------------------------------------- Officer in distress --------------------------------------------------------------------------- |
| `DISTRESS_SHOW_S` | `14` |  |

## `radio/mdt.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `MDT_ON` | `true` | false: no page. The database goes on, it keeps your progress |
| `MDT_PORT` | `8765` | the next nine are tried as well |
| `MDT_REPORT_XP` | `20` | for the arrest report of a case, once |
| `MDT_SENDS` | `4` | messages a tick |
| `ALPR_EVERY_S` | `3` |  |
| `ALPR_RANGE_M` | `32` |  |
| `ALPR_WARRANT` | `0.02` | chance for a car nobody asked about yet |
| `ALPR_STOLEN` | `0.015` | chance for a car nobody asked about yet |

## `radio/radio.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `RADIO_UNSEEN_S` | `0.4` | VISE's overlay does not run in every setup (frame generation, some runners). With a controller the open radio takes the stick and the buttons from the game, so an invisible one looks like a frozen character: the game ... |

## `radio/voice.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `VOICE_DIR` | `"vcpdfr/voice/"` | --------------------------------------------------------------------------- Pre-rendered radio clips in vcpdfr/voice/. Each language pack has its own measured durations. The original clips also serve as a fallback for... |
| `VOICE_GAP_S` | `0.06` |  |
| `VOICE_AS` | `{ ru = "en", uk = "en", tr = "en" }` | shortcut: no recordings in these languages yet, dispatch speaks English. Remove a line once its pack exists. |
| `VOICE_LEN_CHAR` | `{ jason = { j_0 = 0.866, j_1 = 0.750, j_2 = 0.703, j_3 = 0.761, j_4...` | The officer's own lines ("j_" ids) come from VOICE_DIR/<jason\|lucia>/ when that clip is listed here with its measured length; every other clip stays the one in VOICE_DIR. Never list a guessed length. |
| `VOICE_CHARS` | `{ [0x072B3FF4] = "jason", [0xD058819F] = "lucia" }` | character hashes of PLAYER::_GET_PLAYER_CHARACTER_HASH (VISE example protagonist_switcher) |
| `VOICE_PLACE_M` | `2500` | farther than this from every place: "near your position" |
| `VOICE_LEN` | `{ od_alarm = 1.90, kind_accident_2 = 2.619, kind_accident_3 = 2.131...` |  |
| `VOICE_PLACES` | `{ { "ambrosia", -2677.4, 3248.9 }, { "ambrosia", -2888.3, 4299.7 },...` | area names with points (districts from vise-menu's world POI catalog plus the impound places); the nearest point names the area |
| `PLACE_NAMES` | `{ ambrosia = "Ambrosia", balsero = "Balsero", big_pine = "Big Pine"...` |  |

## `renforts/backup.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `BACKUP_SPAWN_M` | `70` |  |
| `BACKUP_FAR_MIN_M` | `100` | the unit starts this far away and drives up |
| `BACKUP_FAR_WANT_M` | `140` | the unit starts this far away and drives up |
| `BACKUP_FAR_MAX_M` | `190` | the unit starts this far away and drives up |
| `BACKUP_START_M` | `95` | a unit on its way to you starts about here, out of your sight |
| `JAM_S` | `5` | not a metre closer for this long, on the way for this long, or this far off: |
| `JAM_RUN_S` | `18` | not a metre closer for this long, on the way for this long, or this far off: |
| `JAM_FAR_M` | `220` | not a metre closer for this long, on the way for this long, or this far off: |
| `JAM_HOPS` | `8` | it goes on from a nearer road point you do not see (at most this often) |
| `BACKUP_COOLDOWN_S` | `90` |  |
| `UNIT_GAP_M` | `40` | two units are never set down closer together than this |
| `RING_FAR_M` | `170` | never set down farther from you than this (cars 200 m away stood still or fell through) |
| `RING` | `{ { 0, 110 }, { 0, 145 }, { 45, 120 }, { -45, 120 }, { 90, 90 }, { ...` | where a pursuit unit is set down around the suspect: { degrees from their direction, metres }, ahead first |
| `BACKUP_STAY_S` | `180` | without a call; during one the unit stays |
| `BACKUP_REJOIN_M` | `90` | the call moved on this far: a parked unit drives after you (a jammed one may park 80 m away) |
| `PARK_BACK_M` | `{ assist = 9, assist2 = 17, assist3 = 25 }` | behind your car, each unit its own place |
| `PARK_CAR_M` | `40` | your car stands this close to you |
| `BACKUP_FAR_M` | `400` |  |
| `BACKUP_GROUP_S` | `120` | without a call the officer helps you this long (in your ped group), then goes back to the car |
| `BACKUP_JOIN` | `true` |  |
| `HELP_NEAR_M` | `60` | a unit this close to the suspect gets out for him |
| `BACKUP_UNITS` | `{ "2-Adam-12", "3-Lincoln-7", "1-Mary-4", "4-Edward-9", "2-Tom-3" }` |  |
| `BACKUP_VULNERABLE_S` | `8` | an officer cannot be hurt until this long after the unit was set down |
| `EMERGENCY_SLOTS` | `{ 0x3B15E7E2, 0x290F4879, 0x3DF45510, 0x6BB95519, 0xC8027E7E }` | roof bar, grille and other police lights |
| `BACKUP_MAX` | `5` |  |
| `BACKUP_TASKS` | `{ "assist", "assist2", "assist3", "swat", "chase", "chase2", "lane" }` |  |
| `CHATTER` | `{ "%s : 10-8, remise en service.", "%s : montrez-moi 10-97 a la sta...` | --------------------------------------------------------------------- Radio traffic --------------------------------------------------------------------- |
| `CHATTER_CLIP` | `{ { "u", 1 }, { "u", 2 }, { "u", 3 }, { "u", 4 }, { "u", 5 }, { "u"...` | the voice clip of each line above: { "u", line number of the unit clips }, { "d", clip id } or { "dcopy" } |
| `CHATTER_MIN_S` | `70` |  |
| `CHATTER_MAX_S` | `160` |  |
| `CODES` | `{ copy = { text = "Vous : 10-4, copie.", voice = { "j_clear" } }, c...` | the player's codes from the F4 menu |

## `renforts/backup_crew.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `BACKUP_FLEET` | `{ { model = STANIER, preset = 0x8BDE041C, weight = 3, uniforms = CI...` |  |
| `SWAT_CREW` | `2` | officers besides the driver |
| `SWAT_CREW_WAIT_S` | `14` | the vehicle leaves after this, even with a smaller crew |

## `renforts/backupmenu.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `BK_HOLD_S` | `0.35` | D-pad Up held this long opens the menu |
| `BK_CLOSE_S` | `10` | closes by itself |
| `BK_UNITS` | `{ { text = "RENFORT POLICE", image = "police", unit = "assist" }, {...` |  |

## `renforts/braquage.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `AIM_STAND_M` | `6` | this far from the suspect's car |
| `AIM_AGAIN_S` | `5` |  |
| `HELP_OUT_S` | `2.5` | between two orders to leave the car |

## `renforts/group.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `GROUP_RANGE_M` | `150` | separation range of the group |
| `GROUP_LOST_M` | `150` |  |
| `GROUP_CHECK_S` | `0.25` |  |
| `GROUP_REPORT_S` | `5` |  |
| `GROUP_FIXED_SEAT` | `false` | Boarding help: the group AI only gets in when it sees the leader climb in. 2026-12-14: with a car from the patrol shop (the player is put into the seat) and after "end patrol" + a new partner the officer stood beside ... |
| `GROUP_FIXED_SEAT` | `true` |  |

## `renforts/partner.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `COP_TALK_M` | `4` |  |
| `PARTNER_ON` | `true` | false = officers no longer offer to ride along |
| `PARTNER_END` | `{ dead = "%s is down.", lost = "You lost %s. They went back to thei...` | what the player reads when the partner is out of the group by themselves |
| `COP_SMALL_TALK` | `{ "Calme jusqu'a present. Trop calme, a mon avis.", "Un type a essa...` |  |
| `COP_PROMPT_M` | `15` | Officers to talk to: every one on foot within C.COP_PROMPT_M gets the game's TALK prompt (the game shows it up close and on the LT lock-on), at most C.COP_PROMPT_MAX. Found with the nearby-people list (the ring scan m... |
| `COP_PROMPT_MAX` | `4` |  |
| `COP_PROMPT_KEY_M` | `3` | On the keyboard only the officer in front of the player: a prompt on everyone around took F away from cars and trunks. The controller keeps the wide reach (lock-on). Next to the player's own car: none. |
| `CALM_COP_M` | `45` | Officers still drew their guns on the armed player at the station (2026-12-11), even with the COP group and SET_EVERYONE_IGNORE_PLAYER. On duty every officer within C.CALM_COP_M gets SET_BLOCKING_OF_NON_TEMPORARY_EVEN... |
| `CALM_FREE_M` | `90` |  |
| `PARTNER_PLATE_S` | `3` | every tick while on duty --------------------------------------------------------------------- The partner works the call: at a stopped car they run the plate after C.PARTNER_PLATE_S, in a pursuit they talk on the rad... |
| `PARTNER_TALK_S` | `22` |  |
| `PARTNER_CHASE_LINES` | `{ "Restez sur lui, j'ai les yeux rives sur l'assiette !", "Il ne s'...` |  |
| `PARTNER_OUT_S` | `3` | The group AI sometimes leaves them behind: seated while the player is out and needs help, or on foot while the player drives off (the plugin's boarding help only runs at a standstill). Only then they are moved. |
| `PARTNER_LEFT_S` | `1.5` |  |
| `PARTNER_LEFT_M` | `15` |  |

## `suspects/armed.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `ARMED_ACT_M` | `30` | only reacts while the officer is this close |
| `ARMED_CATCH_M` | `3.0` |  |
| `ARMED_ESCAPE_M` | `150` |  |
| `ARMED_FIGHT_MAX_S` | `60` |  |
| `ARMED_FISTS_MAX_S` | `25` |  |
| `ARMED_SHOOT` | `true` | fighters get a real pistol from the native plugin (set false for fists only) |
| `ARMED_GUN_WAIT_S` | `4` | how long the fight waits for the plugin's give |
| `ARMED_GIVE_UP` | `0.55` | gives up at this share of the starting health |
| `ARMED_SIGNS` | `{ "la main du conducteur tombe sous le siege", "le conducteur cherc...` |  |

## `suspects/foot.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `FOOT_PICK_MIN_M` | `8` | a suspect this far from the officer at least... |
| `FOOT_PICK_MAX_M` | `90` | ...and at most this far |
| `FOOT_CONTACT_M` | `4.5` | walk this close and the person stops for you |
| `FOOT_STAGE_NEXT` | `{ locate = "Find the person marked in red and walk up", stopped = "...` |  |
| `FOOT_QUESTIONS` | `{ "Que fais-tu ici ?", "As-tu bu ?", "Avez-vous pris quelque chose ...` |  |
| `FOOT_OFFENSES` | `{ { text = "Ivresse publique", fine = 250, proof = "breath_tested",...` | tickets on foot; `applies` says whether it really happened, `proof` the check that shows it (a backed ticket earns more), as C.OFFENSES |
| `FOOT_PLACE_M` | `60` | a pedestrian near the officer: not a cop, not in a car, not ours already `place` (a call across the map): the suspect is the person nearest the reported place (within C.FOOT_PLACE_M), not the one nearest the arriving ... |
| `ANIMAL_MODELS` | `{ ["E16499EB1B7A6734"] = true, ["E5AC21F019D0FEAB"] = true, ["23808...` | Animals are peds too (a seagull became a suspect, 2026-12-11): the 94 models of the VISE ped catalog's "Animals" category (vise-menu ped_catalog_data.hpp; MIT, ACDevkit/Kerosene). Keys are the hex digits without 0x (t... |
| `FOOT_LEVEL_M` | `2.5` | a person stands about level with the officer (not on a roof) |
| `FOOT_FLEE_START_M` | `11` | the person bolts when the officer gets this close |
| `FOOT_CATCH_M` | `3.0` | caught when the officer on foot is this close |
| `FOOT_ESCAPE_M` | `150` |  |
| `FOOT_CHASE_S` | `80` |  |
| `FOOT_BEHIND_S` | `15` |  |
| `FOOT_NEAR_KEEP_M` | `45` | while the officer is this close the chase is not closed as "got away" (2026-12-14: it was, after 80 s, with the officer 10 m behind a walking suspect) |
| `FOOT_CHASE_MAX_S` | `300` |  |
| `FOOT_FLEE_STYLE` | `18` | 2026-12-14: the person only WALKED away; 0-3 all walked (2026-12-17 log). p2 of TASK_FLEE_PED (h,h,i32,u64->) has an unverified meaning: 18 is what a game script passes on foot (dirtracermallrobbery, user-approved 202... |
| `FOOT_BLEND` | `3.0` | move blend ratio: 1 walk, 2 run, 3 sprint |
| `FOOT_RUN_MPS` | `3.0` |  |
| `FOOT_STYLE_S` | `2.0` | the flee order gets this long to make the person run |
| `FOOT_REISSUE_S` | `8` | the flee order is repeated this often |
| `FOOT_MOVE_RATE` | `1.7` |  |

## `suspects/imprevus.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `SURPRISE` | `{ { "restart", 0.28 }, { "shoot", 0.22 }, { "run", 0.25 }, { "yield...` | after a chase: weights. Never the same twice in a row; a car that no longer runs cannot leave. |
| `SURPRISE_NEAR_M` | `30` |  |

## `suspects/mind.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `MIND_NEAR_M` | `28` | the person notices the officer closer than this |
| `MIND_CLOSE_M` | `14` | and gets really tense closer than this |
| `MIND_CALM_BONUS` | `0.45` | stress growth factor when the officer comes on foot, slowly |
| `MIND_SIGNS` | `{ default = { "glances at the nearest exit", "looks over their shou...` |  |

## `suspects/suspect.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `SUSPECT_OWN` | `vise.storage.get("own_suspects") ~= false` | F4 switch, on by default |
| `SPAWN_AHEAD_M` | `60` | centre of a local road search, ahead of the player |
| `SPAWN_ANCHOR_MIN_M` | `35` |  |
| `SPAWN_ANCHOR_MAX_M` | `110` |  |
| `SPAWN_PREP_FOOT_M` | `63` | use the loaded ground on the approach side of the site |
| `SPAWN_PREP_M` | `130` | a call on the map: the suspect is made at the place when the officer gets this close and waits there |
| `PRE_SNAP_M` | `70` | a waiting suspect hangs frozen until the officer is this close (ground loaded), then it is put on the ground |
| `SPAWN_GROUND_MAX_M` | `5` | vehicle height tolerance |
| `SPAWN_LOAD_S` | `8` |  |
| `SPAWN_FIND_S` | `6` |  |
| `SPAWN_FIND_R_M` | `60` | the spawned car is looked for this far around the spot (traffic snaps it to a lane) |
| `SPAWN_SPORTY` | `{ reckless = true, racing = true, hitrun = true, robbery = true, pu...` | kinds that get a fast car |
| `UNIT_ANCHOR_MIN_M` | `12` | Where a helper unit (tow truck, ambulance, backup car) appears. 2026-12-13: units made 40 m (tow) and 70 m (backup) behind a scene were never found ("backup: car not found"): the game's nearby lists only reach 50-66 m... |
| `UNIT_ANCHOR_MAX_M` | `28` |  |
| `UNIT_BEHIND_M` | `14` |  |

## `suspects/traffic.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `POINTS_PER_TICK` | `6` | VEHICLE::GET_CLOSEST_VEHICLE crashes the game in 1.0.2.1: model 0 always, and real model hashes too when that model is not loaded (null CModelInfo read at +0x4AAD563, seen twice). So we never call it. Instead we ask f... |
| `PED_ANY` | `-1` |  |
| `SUSPECT_MIN_MPS` | `0.6` | a callout suspect car moves at least this fast |
| `STREETS` | `{ "Palm Avenue", "Bayview Road", "Coral Way", "Mangrove Lane", "Pel...` |  |
| `PRIORS` | `{ "Petit vol", "Conduite sous influence", "Possession d'une substan...` |  |
| `WARRANTS` | `{ "Defaut de comparaitre devant le tribunal", "Violation de la prob...` |  |
| `CARRY` | `{ { text = "un couteau pliant", arrest = false }, { text = "un sac ...` | found on the driver in a frisk |
| `OPEN_ALCOHOL` | `{ { text = "une bouteille de rhum ouverte", arrest = false }, { tex...` |  |
| `LEGAL_BAC` | `0.08` |  |
| `PLATE_LETTERS` | `"ABCDEFGHJKLMNPRSTUVWXYZ"` | a Florida-style tag "ABC D12" (no I, O, Q: easy to read out) |
| `OFFENSES` | `{ { text = "Passer un feu rouge", fine = 150, proof = nil, applies ...` | Fine catalog. `applies` says whether the offence really happened; `proof` names the check that shows it (a ticket backed by a check earns more). |

## `suspects/types.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `TYPE_CHANCE` | `0.6` | share of drivers with a type, among those whose mood has one |
| `TYPE_DAMAGED` | `0.93` | body health (0..1 in this game) under which the stubborn driver gives in |
| `TYPE_TEASE_S` | `8` | the loudmouth rolls along next to the patrol car this long |
| `TYPE_TEASE_V` | `9.0` |  |
| `TYPE_AWAY_M` | `12` | the pro runs once the officer is this far from the car again |
| `TYPES` | `{ coward = { persona = "panicked", moods = { "flee_early" } }, hoth...` | runner: pro / runaway bail out on foot, so only for guilty drivers without a gun |

## `technique/api.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `API_VERSION` | `"1.3"` |  |
| `API_LOOK_S` | `0.25` | how often the state is compared for the events |
| `API_CALLOUTS` | `64` | of other mods together |
| `API_NOTICES` | `4` | waiting at the same time |
| `HEALTH_WAIT_S` | `20` | --------------------------------------------------------------------- Self check: which parts answer. "wait" for the first seconds, then "missing". --------------------------------------------------------------------- |

## `technique/measure.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `SLOW_TICK_MS` | `30` |  |

## `technique/native.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `NATIVE_WEAPONS` | `{ pistol = { key = 0x5875B5DC, name = "Klose K17", ammo = 120 }, sm...` | Verified weapon keys (vise-menu kCuratedWeaponKits, 1.0.2.1). |
| `NATIVE_GIVE_TIMEOUT_S` | `8` |  |
| `ACQUIRE_WAIT_S` | `2.5` | not in the inventory by then: the normal give |
| `NATIVE_FIGHT_S` | `5.0` |  |
| `GIVE_FIT` | `{ keep = 0, drop = 1, swap = 2, store = 3 }` | What VISE's give does with the weapon that is already in that place. |
| `GIVE_RETRY_S` | `5.0` | VISE takes no give until a script of the game runs |
| `UNIFORM_ANSWER_S` | `4.0` | The uniform on the player's own body: dst = a copy of the player as they are now, own = their own clothes (says what is body), src = a copy of an officer (the clothes). The plugin reads beside the game: 0.2 s, more on... |
| `UNIFORM_TRIES` | `2` |  |
| `LOCKER_BLOCK` | `{ 0x4D8FB4C1, 0xFDA83190, 0x8FD015D8, 0xD27782E3, 0x7065027D, 0xB4E...` | Controls off while a locker panel is open (not the pause menu). Action hashes as in ui_kit_game's BLOCK list, plus walking. PAD::DISABLE_CONTROL_ACTION lasts one tick: call it every tick. |

## `technique/plugin_world.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `PLUGIN_MADE` | `24` | people and cars of one plugin callout at the same time |

## `technique/plugins.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `PLUGINS_ON` | `true` |  |
| `PLUGINS_OFF` | `{}` | names of folders to leave out |
| `PLUGIN_OFFER_S` | `45` | a prepared callout waits this long for a free moment |
| `PLUGIN_PREPARE_S` | `25` | the next call when a plugin does not get its one ready |
| `PLUGIN_ERRORS` | `5` | the same place may fail this often before it is switched off |

## `technique/resume.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `WORK_SAVE_S` | `1` | how often the work is looked at |
| `STAMP_SAVE_MS` | `40000` | well inside C.SESSION_GAP_MS |

## `technique/teleport.luau`

| Setting | Default | Meaning |
| --- | --- | --- |
| `TP_FREEZE_S` | `2.5` | hold still this long at the target while the ground loads |
| `TP_LIFT_M` | `0.6` | arrive a little above the station's z |
| `PLACES_MAX` | `100` |  |
