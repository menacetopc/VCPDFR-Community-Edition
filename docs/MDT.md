# The police computer (MDT)

A web page that belongs to your game: on the second screen, in a window beside the game, or on your phone. It fills itself while you play.

**Open it:** `http://localhost:8765` in any browser on your PC, or from the radio under "Dispatch and missions", "Police computer". The page runs as long as the game runs.

| Page | What it does |
| --- | --- |
| Overview | the call on offer with Accept and Decline, the current call, the driver license and the car of the person you stopped, quick actions |
| Characters | your officers, each with name, badge, portrait, career and figures. Create, change and choose them here |
| Calls | every call with place, result and what happened during it |
| Lookup | everybody whose papers you checked and every car whose plate was run, with record and history. Asks dispatch for a plate you see on the road |
| Plate reader | reads the cars around you while you drive and speaks up for stolen cars and wanted owners |
| Case files | charges, what was proven, pictures of the evidence, photos of the crime scene, and the verdict with fine and prison time |
| Evidence | where each piece is: backpack, trunk, station or lost |
| Reports | incident, arrest, citation, traffic stop, search, impound, accident, death, patrol. What the game knows is filled in. Kinds of your own with your own fields |
| Radio | all pages of the radio in the game, with the same rules |
| Notes, Statistics, Radio codes | notes, all your shifts, the 10-codes |
| Settings | phone access, state of the plugins |

The page speaks the language of the mod. An arrest report for a case earns a little experience, once per case.

The page knows only what you found out: a name appears after the ID check, a car after its plate was run.

## Characters

Up to eight officers, each with a career of their own: rank, experience, money, reputation, weapons, uniform, military service and figures for their whole life. What you played before belongs to the first one.

- **Change** in the police computer or in the radio under "Duty and equipment", "Characters". Only off duty, without prisoners and with all evidence handed in.
- **Name, badge, callsign and a note** are written in the police computer.
- **Portrait:** stand in front of the camera in the game and press "Portrait from the game".
- **Shared by all:** the patrol cars of the garage, your settings, and the files of people and cars.

The body in the game stays the one of Jason or Lucia. A character changes the uniform, not the face.

## On the phone or tablet

Settings, "Phone or tablet", switch it on. The page then shows an address and a PIN. Open the address on the other device, which has to be in the same home network, and enter the PIN. The switch is off again after each start of the game.

Without that switch only your own PC can open the page. Nothing is sent to the internet.

## Your files

Everything is in `scripts/vcpdfr_mdt/` in the game folder: `data.json` and the folder `photos`. Updates do not touch it. To start over, close the game and delete the folder. A photo shows the game window only. When Windows does not hand out the picture, a drawing takes its place.

## Settings

In `settings.luau`, see [CUSTOMIZE.md](CUSTOMIZE.md):

| Name | Default | Meaning |
| --- | --- | --- |
| `MDT_ON` | `true` | `false` turns the police computer off |
| `MDT_PORT` | `8765` | the number in the address. If it is taken, the next free one of ten is used |
| `MDT_REPORT_XP` | `20` | experience for an arrest report |
| `ALPR_EVERY_S`, `ALPR_RANGE_M` | `3`, `32` | how often and how far the plate reader looks |

## For authors

Your calls, radio rows and arrests appear by themselves. Beyond that, the [API](API.md) has `vcpdfr.mdt`, `vcpdfr.mdt_message` and the event `vcpdfr.mdt.report`.

How it works inside: the script `radio/mdt.luau` sends facts to the plugin `vcpdfr_core`, which keeps the files and serves the page (`plugins-source/vcpdfr_core/src/mdt`, page in `web`). A button on the page is a row of the radio. The game checks it again before it does anything.

| Address | Does |
| --- | --- |
| `GET /api/news?rev=&boot=` | everything that changed since `rev` |
| `POST /api/do` `{ id, value, page }` | an order for the game |
| `POST /api/save` `{ into, id, value, filed }` | saves a report, note or report type |
| `POST /api/delete` `{ into, id }` | deletes one of those |
| `GET /items/x.png`, `/photos/x.jpg` | pictures |

Every `POST` needs the header `X-VCPDFR: 1`. Other devices need the cookie from `POST /api/login` `{ pin }`.

Not tested in the game yet, see [TESTING.md](TESTING.md).
