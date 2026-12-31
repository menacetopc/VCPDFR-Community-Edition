<!-- Written by tools/build-reference.py. Change the code, then run it again. -->
# Events

72 events on the VISE event bus. What they carry is described in [PLUGINS.md](../PLUGINS.md) and, for other mods, in [API.md](../API.md).

| Event | Sent by | Heard by |
| --- | --- | --- |
| `vcpdfr.action` | `technique/api.luau` | other mods |
| `vcpdfr.arrest` | `technique/api.luau` | other mods |
| `vcpdfr.call` | `technique/api.luau` | `carriere/departments.luau` |
| `vcpdfr.core.backup.drop` | `renforts/backup.luau` | `vcpdfr_core/backup.rs` |
| `vcpdfr.core.backup.off` | `vcpdfr_core/backup.rs` | `renforts/backup.luau` |
| `vcpdfr.core.backup.report` | `vcpdfr_core/backup.rs` | `renforts/backup.luau` |
| `vcpdfr.core.backup.reset` | `renforts/backup.luau` | `vcpdfr_core/backup.rs` |
| `vcpdfr.core.backup.step` | `renforts/backup.luau` | `vcpdfr_core/backup.rs` |
| `vcpdfr.core.gate` | other mods or nobody | `vcpdfr_core/gate.rs` |
| `vcpdfr.core.gate.toggle` | other mods or nobody | `vcpdfr_core/gate.rs` |
| `vcpdfr.core.group.check` | `renforts/group.luau` | `vcpdfr_core/group.rs` |
| `vcpdfr.core.group.out` | `vcpdfr_core/group.rs` | `renforts/group.luau` |
| `vcpdfr.core.group.reset` | `renforts/group.luau` | `vcpdfr_core/group.rs` |
| `vcpdfr.core.locker.armour` | `vcpdfr_core/locker.rs` | `carriere/locker.luau` |
| `vcpdfr.core.locker.bring` | `carriere/locker.luau` | `vcpdfr_core/locker.rs` |
| `vcpdfr.core.locker.brought` | `vcpdfr_core/locker.rs` | `carriere/locker.luau` |
| `vcpdfr.core.locker.clear` | `carriere/locker.luau` | `vcpdfr_core/locker.rs` |
| `vcpdfr.core.locker.fuel` | `carriere/locker.luau` | `vcpdfr_core/locker.rs` |
| `vcpdfr.core.locker.healed` | `vcpdfr_core/locker.rs` | `carriere/locker.luau` |
| `vcpdfr.core.locker.kit` | `carriere/locker.luau` | `vcpdfr_core/locker.rs` |
| `vcpdfr.core.locker.pump` | `carriere/locker.luau` | `vcpdfr_core/locker.rs` |
| `vcpdfr.core.locker.pumped` | `vcpdfr_core/locker.rs` | `carriere/locker.luau` |
| `vcpdfr.core.locker.repair` | `carriere/locker.luau` | `vcpdfr_core/locker.rs` |
| `vcpdfr.core.locker.reset` | `carriere/locker.luau` | `vcpdfr_core/locker.rs` |
| `vcpdfr.core.mdt.career` | `vcpdfr_core/mdt/mod.rs` | `carriere/departments.luau` |
| `vcpdfr.core.mdt.db` | `vcpdfr_core/mdt/mod.rs` | `carriere/departments.luau`, `radio/mdt.luau` |
| `vcpdfr.core.mdt.do` | `vcpdfr_core/mdt/mod.rs` | `radio/mdt.luau` |
| `vcpdfr.core.mdt.open` | `radio/mdt.luau` | `vcpdfr_core/mdt/mod.rs` |
| `vcpdfr.core.mdt.photo` | `radio/mdt.luau` | `vcpdfr_core/mdt/mod.rs` |
| `vcpdfr.core.mdt.put` | `radio/mdt.luau` | `vcpdfr_core/mdt/mod.rs` |
| `vcpdfr.core.mdt.restore` | `carriere/departments.luau` | `vcpdfr_core/mdt/mod.rs` |
| `vcpdfr.core.mdt.start` | `radio/mdt.luau` | `vcpdfr_core/mdt/mod.rs` |
| `vcpdfr.core.mdt.up` | `vcpdfr_core/mdt/mod.rs` | `radio/mdt.luau` |
| `vcpdfr.core.mdt.watched` | `vcpdfr_core/mdt/mod.rs` | `radio/mdt.luau` |
| `vcpdfr.core.ping` | `gyrophares/yield.luau`, `radio/voice.luau`, `renforts/backup.luau`, `renforts/group.luau` and 2 more | `vcpdfr_core/lib.rs`, `vcpdfr_gear/main.cpp`, `vcpdfr_ui/lib.rs` |
| `vcpdfr.core.plugins.found` | `vcpdfr_core/plugins.rs` | `technique/plugins.luau` |
| `vcpdfr.core.plugins.list` | `technique/plugins.luau` | `vcpdfr_core/plugins.rs` |
| `vcpdfr.core.pong` | `vcpdfr_core/lib.rs` | `carriere/locker.luau`, `garage/shop.luau`, `gyrophares/yield.luau`, `radio/mdt.luau` and 6 more |
| `vcpdfr.core.screen` | `vcpdfr_core/lib.rs` | other mods |
| `vcpdfr.core.shop.cancel` | `garage/shop.luau` | `vcpdfr_core/shop.rs` |
| `vcpdfr.core.shop.done` | `vcpdfr_core/shop.rs` | `garage/shop.luau` |
| `vcpdfr.core.shop.dress` | `garage/shop.luau` | `vcpdfr_core/shop.rs` |
| `vcpdfr.core.shop.reset` | `garage/shop.luau` | `vcpdfr_core/shop.rs` |
| `vcpdfr.core.tp` | `technique/teleport.luau` | `vcpdfr_core/teleport.rs` |
| `vcpdfr.core.tp.cancel` | `technique/teleport.luau` | `vcpdfr_core/teleport.rs` |
| `vcpdfr.core.voice.failed` | `vcpdfr_core/voice.rs` | `radio/voice.luau` |
| `vcpdfr.core.voice.play` | `radio/voice.luau` | `vcpdfr_core/voice.rs` |
| `vcpdfr.core.yield.release` | `gyrophares/yield.luau` | `vcpdfr_core/yield.rs` |
| `vcpdfr.core.yield.reset` | `gyrophares/yield.luau` | `vcpdfr_core/yield.rs` |
| `vcpdfr.core.yield.state` | `vcpdfr_core/yield.rs` | `gyrophares/yield.luau` |
| `vcpdfr.core.yield.step` | `gyrophares/yield.luau` | `vcpdfr_core/yield.rs` |
| `vcpdfr.custody` | `technique/api.luau` | other mods |
| `vcpdfr.db` | other mods or nobody | `vcpdfr_core/mdt/file.rs` |
| `vcpdfr.department` | `carriere/departments.luau` | other mods |
| `vcpdfr.duty` | `technique/api.luau` | other mods |
| `vcpdfr.evidence` | `controles/evidence.luau` | other mods |
| `vcpdfr.gear.acquire` | `technique/native.luau` | `vcpdfr_gear/main.cpp` |
| `vcpdfr.gear.acquire.done` | `vcpdfr_gear/main.cpp` | `technique/native.luau` |
| `vcpdfr.gear.pong` | `vcpdfr_gear/main.cpp` | `technique/api.luau` |
| `vcpdfr.gear.uniform` | `technique/native.luau` | `vcpdfr_gear/main.cpp` |
| `vcpdfr.gear.uniform.done` | `vcpdfr_gear/main.cpp` | `technique/native.luau` |
| `vcpdfr.gear.weapon` | `technique/native.luau` | `vcpdfr_gear/main.cpp` |
| `vcpdfr.gear.weapon.cancel` | `technique/native.luau` | `vcpdfr_gear/main.cpp` |
| `vcpdfr.gear.weapon.done` | `vcpdfr_gear/main.cpp` | `technique/native.luau` |
| `vcpdfr.mdt.report` | `radio/mdt.luau` | other mods |
| `vcpdfr.ready` | `technique/api.luau` | other mods |
| `vcpdfr.search` | `controles/search.luau` | other mods |
| `vcpdfr.stop` | `technique/api.luau` | other mods |
| `vcpdfr.ui.frame` | `affichage/ownui.luau` | `vcpdfr_ui/lib.rs` |
| `vcpdfr.ui.gone` | `vcpdfr_ui/lib.rs` | `affichage/ownui.luau` |
| `vcpdfr.ui.hidden` | `vcpdfr_ui/lib.rs` | `affichage/ownui.luau` |
| `vcpdfr.ui.pong` | `vcpdfr_ui/lib.rs` | `affichage/ownui.luau`, `technique/api.luau` |
