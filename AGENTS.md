# Working on VCPDFR

For everybody, human or AI, who continues this project. Read `docs/ARCHITECTURE.md` next.

## Rules of the owner

- **Do not change VISE.** It is the ground we build on. Everything from Leonida Dispatch may be rebuilt.
- **Commits** run under `menacetopc` with the anonymous GitHub address. The message is a short changelog. An AI is named as co-author. No links to chat sessions, no other data of the AI.
- **English** on GitHub. The comments in the code are partly French, from the original.
- **Searching** works as in Leonida Dispatch, from the radio. Only its look is new: objects as pictures, green legal, red illegal. Y searches bodies, pressed again it handcuffs them, and nothing else. Dead stays dead and nobody gets up; only an ambulance takes them.
- **The player is Jason Duval**, always as a police officer. No names or characters of their own; progress differs by department.
- **Releases** only when the owner says so. A tag `v1.2.3` publishes at once.
- **Say honestly** what has not been tested in the game.
- **Credits** to Fritix, Zockernext and the others stay (GPL-3.0). Pictures are listed in `CREDITS.md`.

## Before every commit

```powershell
.\tools\build-plugins.ps1 -Installer -Sdk <VISE developer SDK>
.\tools\verifier.ps1 -Sdk <VISE developer SDK> -Vise <VISE runner bundle>
python tools\build-reference.py
```

Without Windows: push to the branch `dev`. GitHub does all of it (`.github/workflows/build.yml`). Merge into `main` when it is green.

## Where things are

| I want to change | Look at |
| --- | --- |
| a call | `scripts/lib/vcpdfr/missions/calls.luau` |
| arrests, orders with the weapon | `scripts/lib/vcpdfr/controles/command.luau` |
| handcuffs for somebody on the ground | `scripts/lib/vcpdfr/controles/downed.luau` |
| evidence, crime scenes | `scripts/lib/vcpdfr/controles/evidence.luau`, `missions/crime_scene.luau`, `carriere/prosecutor.luau` |
| departments, careers, patrol zones | `scripts/lib/vcpdfr/carriere/departments.luau` |
| the database | `plugins-source/vcpdfr_core/src/mdt/file.rs`, `db.rs` |
| plugin SDK | `scripts/lib/vcpdfr/sdk.luau`, `technique/plugins.luau`, `technique/plugin_world.luau`, `docs/PLUGIN-SDK.md`, `examples/plugins` |
| police computer | `scripts/lib/vcpdfr/radio/mdt.luau`, `plugins-source/vcpdfr_core/src/mdt`, page in `plugins-source/vcpdfr_core/web`, `docs/MDT.md` |
| settings and modules of the player | `scripts/lib/vcpdfr/technique/custom.luau` and `docs/CUSTOMIZE.md` |
| searching, the objects and their pictures | `scripts/lib/vcpdfr/controles/search.luau`, `items.luau`, `tools/build-items.py` |
| weapons, items, uniforms | `scripts/lib/vcpdfr/technique/native.luau`, `plugins-source/vcpdfr_gear` |
| the radio | `scripts/lib/vcpdfr/radio/` |
| the hint beside the weapon wheel | `scripts/lib/vcpdfr/affichage/roue.luau` |
| the API for other mods | `scripts/lib/vcpdfr/technique/api.luau` and `docs/API.md`, always both |
| texts | `locales/*.json`, then `python tools/build-locales.py` |
| the launcher | `installer/Installer.cs` (C# 5, because Windows' own compiler builds it) |

## Traps

- VISE allows 64 `vise.events.on` for a script, the mod uses about 40. A test that builds the mod several times counts them all.
- VISE allows eight `vise.on_tick` for a script, and all eight are taken. Add new work to one that exists.
- New values go into `C`, new shared functions into `V`: then players can change them (`docs/CUSTOMIZE.md`).
- Angles of the game are radians. See ARCHITECTURE.md, Headings.
- A file may have at most 262144 bytes, so new systems get their own module.
- Two mods at once do everything twice. The launcher removes the files of the former mods; keep that list complete.
- VISE names the save file after the script. Renaming `vcpdfr.luau` loses the career unless the launcher moves it (`OldNames`).
- The version stands in `mods.json` and as `C.MOD_VERSION` in `scripts/vcpdfr.luau`. Both must match.
- Tests with `@sans-script-principal` run with the modules only and are much faster.
