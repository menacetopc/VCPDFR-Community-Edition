# VCPDFR Community Edition

![VCPDFR Community Edition](docs/banner.jpg)

**The free police mod for GTA VI on PC.** Go on duty, patrol the streets, take calls over the radio, pull drivers over and chase suspects. SWAT operations and a separate military service are included.

[Download](https://github.com/menacetopc/VCPDFR-Community-Edition/releases) · [Report a problem](https://github.com/menacetopc/VCPDFR-Community-Edition/issues) · [Credits](CREDITS.md)

> **Status:** version 1.0.0 is in preparation. The changes in this edition have not been fully tested in the game yet.

## Contents

- [What is new in this edition?](#what-is-new-in-this-edition)
- [All features](#all-features)
- [Launcher](#launcher)
- [Installation](#installation)
- [First steps in the game](#first-steps-in-the-game)
- [Controls](#controls)
- [Troubleshooting](#troubleshooting)
- [For authors of other mods](#for-authors-of-other-mods)
- [For developers](#for-developers)

## What is new in this edition?

This edition is built on Leonida Dispatch 1.1.12-fr.3.50 by Fritix. These things have changed:

### Arrests

| Before | Now |
| --- | --- |
| The suspect faced the wrong way and the animations did not match. | Both characters stand in the right place, at the right angle. |
| They stood inside each other before the animation and pushed each other away. | They are placed right before the start and no longer push each other. |
| Moving could cancel the animation. | Walking, aiming and shooting are blocked while it plays. The camera stays free. |
| An arrest could start from up to 3 m away. | You step up to 1.8 m. If you are too far away, a hint tells you. |
| If the animation was cut off, the characters stayed inside each other. | Both return to where they stood, and the handcuffs still go on. |

### Radio and calls

- **Hint beside the weapon wheel:** hold LB or Tab, and a radio icon to the right of the wheel shows how to open the radio.
- **Automatic detection:** the hint switches between controller and keyboard and shows your own key bindings.
- **Calls by radio:** on the controller, you answer calls with the radio. It opens directly on the waiting call.
- **Buttons pressed together:** LB and the D-pad also work when you press both at the same time.

### Headings

The game measures angles in radians, but the mod passed degrees in many places. This is fixed for:

- backup units, tow trucks, ambulances and units that secure the lane
- roadblocks, spike strips and parked units
- helicopters, accident scenes, and the boats and aircraft of the military service
- vehicles in the garage and the car you have brought to you
- your character while searching a vehicle

### Launcher

- New design with a sidebar, its own logo and its own picture
- Updates come from this repository
- Settings from the Leonida Dispatch launcher are carried over

### Searching instead of looting

- On duty, Y next to a body searches it instead of looting. Off duty the game is unchanged
- Press Y again to handcuff: dead or knocked out, the person stays on the ground with the hands behind the back
- Then call an ambulance by radio. The prisoner transport does not take the injured
- People you have stopped and vehicles are searched from the radio
- What is found appears one after the other as 3D pictures in a menu at the bottom: green is legal, red is illegal
- 38 objects, from keys to cocaine

### Evidence

- Illegal finds go into the backpack on your back, with the name of the person they belong to
- Put them into the trunk of your patrol car and hand them in at the station. Only that closes the call: until then there is no new one. Everything is saved
- The prosecution weighs each case. All the evidence: a bonus on experience and pay that grows with the crime. Something missing: half of it
- Too little evidence for the crime: no charges and no reward, not even for the arrest. The same when the car burns with the evidence
- After a shooting: secure weapons and cartridge cases at numbered markers and take a photo of the scene

### 17 departments, 17 careers

- You are Jason Duval. In each department you rise from Cadet to Captain on your own merit
- Each has its rank, money, reputation and weapons
- Each wears its own uniforms from the game: patrol, motorcycle, marine, pilot, airport, beach, depending on the department
- Each has a patrol zone around its station, the Highway Patrol has all of Leonida
- Change at the station, in the radio or in the police computer, reset one career or all
- A database in the background keeps everything, with daily copies

### Police computer (MDT)

- A web page beside the game: second screen, phone or tablet, in eight languages
- Case files with charges, pictures of the evidence, crime scene photos and the verdict
- Lookup of people and cars, plate reader, calls, evidence, statistics
- Reports filled in by the game, and report types of your own
- The whole radio as buttons. [How it works](docs/MDT.md)

### A base for your own plugins

- Laid out like LSPD First Response: `Plugin`, `Callout`, `Functions`, `Events`, `World`, `GameFiber`
- A plugin is a folder. Copy it in and it is found
- A mistake in a plugin stays in the plugin
- [How to write one](docs/PLUGIN-SDK.md), with a [complete example](examples/plugins/ExampleCallouts)

### Make it your own

- All settings of all scripts can be changed in one file that no update touches
- Modules of your own can hook into every function, add rows to the radio and calls of their own: [how it works](docs/CUSTOMIZE.md)

### Built from source

- `leonida_native.asi`, a compiled file without its source, is gone. VISE gives weapons and items now.
- The other three plugins are rebuilt as `vcpdfr_core`, `vcpdfr_gear` and `vcpdfr_ui`. GitHub builds them from the code in this repository.
- Scripts and plugins talk through events instead of a file on the disk. Every request is answered.
- Every change is tested automatically on Windows.

### Open to other mods

- An API lets other mods add their own calls, read the officer's state and listen to events
- A self check writes to `vise.log` which parts are running

### Name

- Script, folders, menus and saved career are named VCPDFR
- The launcher takes over an existing career, keeps a copy of the original and removes the old mod files

## All features

### Patrol and career

- Go on duty at a police station, as a regular patrol or a SWAT unit
- 9 ranks from Cadet to Captain, with experience, money and reputation
- Free patrol, goals for each shift and a report at the end of your duty
- Rules on the use of force: unjustified arrests cost experience
- A partner who rides along, gets out with you and helps in shootouts

### Radio and dispatch

- A hand-held radio as the menu for dispatch, citizens, backup, duty, vehicle and settings
- Accept, decline or request calls, or pick a specific one
- Radio codes, availability and a history of recent messages
- Plate checks, wanted vehicles and a distress call for officers in danger
- Updates on the way to a call that can change the situation

### 39 types of calls

| Area | Examples |
| --- | --- |
| Traffic | red light violation, reckless driver, drunk driver, wrong-way driver, street race, accident, hit and run |
| Wanted | stolen vehicle, fugitive, getaway car, pursuit in progress |
| On foot | shoplifting, snatch theft, disturbance, public intoxication, suspicious or armed person, trespassing |
| Armed | bank alarm, shooting at a gas station or shop, gang shootout, ambush, officer in distress |

Situations do not always play out the same way. Suspects may surrender, flee again, attack or run off on foot. More enemies and rooftop shooters can appear in shootouts.

### Traffic stops and arrests

- Hand on the holster as a warning: people calm down, get nervous, give up or draw
- A flashlight at the windows of a stopped car shows at night what lies open in it
- Pull vehicles over, and the driver parks at the side of the road
- Check ID, license, plate and warrants
- Ask questions, run a breath test
- Search people, bodies and vehicles: the finds appear as pictures, and above each stands whether it is legal
- Give a warning, write a ticket, make an arrest or let the driver go
- Aim your weapon and give orders
- Drive prisoners to the station yourself or call a transport

### Backup and emergency services

- Patrol units, pursuit units and SWAT
- Helicopter and roadblocks with spike strips *(experimental)*
- Ambulance, tow truck and prisoner transport
- The officer holds a prisoner by the arm on the way to the van. You can do the same, in the radio under the interactions *(experimental)*
- Units that stay at the scene and follow you when it moves

### SWAT / NOOSE

- Has to be earned: from the rank of Sergeant on, in each department on its own
- High-risk calls only
- Heavy and light tactical outfits
- Carbine with attachments and a service pistol
- Armored vehicles with a choice of liveries

### Military service *(experimental)*

- A separate service at Mile Zero Air Station, with its own ranks and HUD
- A fighter jet and three helicopters
- 18 missions, such as escort, sea rescue, air combat, reconnaissance and hijacked aircraft
- Radio negotiations whose outcome depends on you

### Garage, weapons and clothing

- Police vehicles in several categories, including a motorcycle
- Preview before you buy, liveries and parts
- Light bars, light patterns, siren and traffic that makes way
- Armory with attachments
- Locker room with uniforms, body armor, healing and ammunition
- A flashlight at the start of every shift, free
- Quick repair on the spot for $100

### Languages and performance

- Texts: English, German, French, Spanish, Simplified Chinese, Russian, Ukrainian and Turkish
- Radio voices: English, German, French, Spanish and Chinese, chosen separately
- Low-end PC mode with fewer suspects and units

## Launcher

![Home page](docs/launcher-home.png)

- Installs, updates and removes the mod, and keeps your career
- Sets up VISE automatically when it is missing
- Finds the folder of your build and explains what is wrong if it does not fit
- Verifies downloads before installing them
- Sets options, keys, text language and voice language

| Settings | Controls |
| --- | --- |
| ![Settings](docs/launcher-settings.png) | ![Controls](docs/launcher-controls.png) |

## Installation

**Requirements:** Windows, GTA VI version `1.0.2.1` and a supported build such as LARP or Vodka. The launcher installs [VISE](https://github.com/letilav0/VISE) 0.8.0 or newer if needed.

1. Download the launcher from the [releases](https://github.com/menacetopc/VCPDFR-Community-Edition/releases) and close the game.
2. Choose the text language, the voice language and your keyboard.
3. Choose the folder of your **build**. This is not the GTA VI folder, but the one with `larp.exe`, `vodka.exe` or your build's own program.
4. Click **Install mod**, then **Launch game**.

**Already using Leonida Dispatch?** Install over it with the launcher. It takes over your career and removes the old mod files, because both mods cannot run side by side.

## First steps in the game

1. Drive to a police station, open the radio and go on duty.
2. Choose your patrol type, uniform, weapons and vehicle.
3. Wait for a call or request one yourself.
4. Follow the marker and handle the situation. Call backup by radio.
5. Finish the call and rise through the ranks.

## Controls

| Action | Controller | Keyboard |
| --- | --- | --- |
| Open the radio | hold LB, then D-pad down | F6 |
| Accept a call | by radio, first line | Alt + Y |
| Decline a call | by radio, second line | Alt + N |
| Pull over, interact | D-pad left | Alt + R |
| Talk to a person nearby | Y | Alt + R |
| Give an order, arrest at close range (while aiming) | X | Alt + G |
| Backup | by radio | Alt + B |
| Prisoner transport | RB + D-pad right | Alt + T |
| Hand on the holster | LB + D-pad right | Z (AZERTY: W) |
| End a call | LB + D-pad left | Alt + X |
| Emergency lights | RB + D-pad up or L3 | Q (AZERTY: A) |
| Siren | RB + D-pad down | G |

**In military service**

| Action | Controller | Keyboard |
| --- | --- | --- |
| Accept a mission | D-pad right | Alt + Y |
| Decline a mission | LB + D-pad left | Alt + N |
| Flares | RB + D-pad down | Alt + B |
| Answer by radio | D-pad left, up or right | 1, 2 or 3 |

You can change the keyboard keys in the launcher or in the radio under **Settings**. For the radio on the controller, LB + R3 and LB + View are also available.

## Troubleshooting

- **The mod does not load:** check in the launcher that the right build folder is selected, then reinstall the mod.
- **Something does not work:** look for `health:` in `vise.log`. It shows whether the plugins `core`, `gear` and `ui` are running.
- **The radio icon is in the wrong place:** its position and the weapon wheel key are at the top of `scripts/lib/vcpdfr/affichage/roue.luau`.
- **Reporting a bug:** open an [issue](https://github.com/menacetopc/VCPDFR-Community-Edition/issues) with your build, the mod version, the steps to reproduce it and your `vise.log`. Remove personal details and paths first.
- **Antivirus:** some scanners may flag the launcher. The source code is open in this repository, and GitHub builds the launcher and all plugins from it.

## For authors of other mods

Add your own calls with a few lines, without changing VCPDFR:

```luau
vise.exports.call("vcpdfr.register_callout", "mymod.theft", {
    title = "Theft at the harbor",
    brief = "A man is carrying boxes out of a warehouse.",
    on_foot = true, crime = "theft", places = { "shop" },
})
```

All functions, fields and events are in the [API documentation](docs/API.md), a complete mod is in [examples](examples/harbor_calls.luau).

## For developers

| Folder | Contents |
| --- | --- |
| `scripts/` | the mod in Luau, with pictures and radio voices |
| `plugins-source/` | the source code of the three plugins |
| `docs/` | how everything works, and a reference of all interfaces |
| `examples/` | an example for the API |
| `locales/` | all translations |
| `installer/` | the launcher |
| `tests/`, `tools/` | tests and tools |

The script, its folders and the saved career are named `vcpdfr`. Start with the [documentation](docs/README.md) and the [working rules](AGENTS.md).

**Publishing a new version**

1. Enter the new number in `mods.json` and as `C.MOD_VERSION` in `scripts/vcpdfr.luau`, and describe the changes in `RELEASE-NOTES.md`.
2. Create a tag with the same number, for example `v1.0.1`. GitHub then builds and publishes the launcher.

## License and credits

[GPL-3.0](LICENSE). This edition is based on [Leonida Dispatch](https://github.com/Fritix8477/leonida-dispatch) by **Fritix**, which grew out of Leonida Patrol by **Zockernext**. Everyone involved is listed in the [credits](CREDITS.md).

An independent community project, not affiliated with Rockstar Games or Take-Two Interactive.

By menacetopc. Co-author: Claude. Powered by Claude
