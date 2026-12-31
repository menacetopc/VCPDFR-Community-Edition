# The police computer (MDT)

A web page that belongs to your game: on the second screen, in a window beside the game, or on your phone. It fills itself while you play.

**Open it:** `http://localhost:8765` in any browser on your PC, or from the radio under "Dispatch and missions", "Police computer". The page runs as long as the game runs.

| Page | What it does |
| --- | --- |
| Overview | the call on offer with Accept and Decline, the current call, the driver license and the car of the person you stopped, quick actions |
| Career | Jason Duval in each department: rank, figures, the map of the patrol zones. Change department or reset the progress here |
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

## Career and patrol zones

You are always Jason Duval. Each of the 17 departments has a progress of its own, from Cadet to Captain: rank, experience, money, reputation, weapons, uniforms, military service and figures.

- **Choose** at a station when you go on duty, in the radio under "Duty and equipment", "Department and career", or here. Only off duty, without prisoners and with all evidence handed in. The station of your first shift decides where you begin.
- **Uniform:** each department wears its own. The locker offers only those, and pieces of them. Mask, vest and gloves can also come from the NOOSE equipment, which carries no badge. SWAT duty has the NOOSE outfits.
- **Patrol zone:** the land nearer to the station of your department than to any other. Dispatch calls you only there. The Leonida Highway Patrol and SWAT duty have all of Leonida.
- **SWAT duty** is open from the rank of Sergeant on, counted in each department on its own. `SWAT_RANK` changes the rank.
- **Reset** one department or all of them. The last reset of a single one can be taken back.
- **Shared by all:** the patrol cars of the garage, your settings, and the files of people and cars.

What you played before belongs to the department of the uniform you wore.

## On the phone or tablet

Settings, "Phone or tablet", switch it on. The page then shows an address and a PIN. Open the address on the other device, which has to be in the same home network, and enter the PIN. The switch is off again after each start of the game.

Without that switch only your own PC can open the page. Nothing is sent to the internet.

## Your files

A database (SQLite) runs in the background as long as the game runs: `scripts/vcpdfr_mdt/vcpdfr.db`. It holds everything on this page and a copy of your careers. It works without the page too.

- Once a day it makes a copy in the folder `backup`; the newest three stay.
- If the database is damaged, it is kept under another name and the newest copy goes on.
- If the save file of the mod is lost, your careers come back from the database by themselves.

Photos are in the folder `photos`. Updates do not touch any of this. To start over, use the reset above; deleting the folder deletes the files of people and cases.

A photo shows the game window only. When Windows does not hand out the picture, a drawing takes its place.

## Settings

In `settings.luau`, see [CUSTOMIZE.md](CUSTOMIZE.md):

| Name | Default | Meaning |
| --- | --- | --- |
| `MDT_ON` | `true` | `false` turns the page off. The database goes on |
| `MDT_PORT` | `8765` | the number in the address. If it is taken, the next free one of ten is used |
| `MDT_REPORT_XP` | `20` | experience for an arrest report |
| `ZONES_ON` | `true` | `false`: calls everywhere, whatever the department |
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
