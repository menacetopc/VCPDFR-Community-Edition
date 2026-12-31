# Credits

VCPDFR Community Edition is a modified version of [Leonida Dispatch](https://github.com/Fritix8477/leonida-dispatch) 1.1.12-fr.3.50 by **Fritix**, changed since 2026-12-31. It is published under the same license, [GPL-3.0](LICENSE).

- **Fritix**: Leonida Dispatch (radio, missions, SWAT, garage, translations, voice-over, original launcher)
- **Zockernext** and the contributors of Leonida Patrol: the original patrol code and plugins
- **ItsMK1 / Florinida FR** (GPL-3.0): radio, roadblocks and responder concepts; the layout and safeguards of the paired arrest animation; the clip, layout, timing and held pose of the handcuffing on the ground; the hand on the prisoner's arm, with its clips and measurements; the idea of finding the trunk floor for evidence; where the stations of Belville, Waning Sands, Kelly County and Leonard County stand; the models of the Highway Patrol
- **letilav0** and contributors: VISE, the script runtime and UI kit
- Kerosene / ACDevkit, GTA VI Explorer, LPDFR for GTA VI, Save Garage / NotHGM, RadioReference, FFmpeg
- Voices: Qwen3-TTS, Piper, Kokoro and the datasets listed in the notices. Some historical voice resources come from RyanSpeech (CC BY-NC-SA 4.0). All voices are synthetic.
- Launcher picture: provided by menacetopc
- Objects found in a search: modelled for this mod and rendered with Blender (`tools/build-items.py`)
- Fonts: Noto Sans CJK SC, Source Sans 3, Inter, Barlow Condensed

Full texts: [third-party notices](scripts/vcpdfr/third_party_notices.txt).

This is an independent community project. It is not affiliated with Fritix, Rockstar Games or Take-Two Interactive.

## Plugin SDK

The layout of the plugin SDK follows the API of [LSPD First Response](https://www.lcpdfr.com/downloads/gta5mods/g17media/7792-lspd-first-response/) by G17 Media, so that authors find familiar names. None of its code is used, and there is no connection to its authors.

## Police computer

The idea of an external MDT that is fed by the game comes from [ReportsPlus](https://github.com/Guess1m/ReportsPlus) by Guess1m for LSPDFR. None of its code or pictures are used. The plugin uses the Rust libraries `serde_json`, `getrandom` (MIT or Apache-2.0) and `rusqlite` (MIT) with SQLite (public domain), and `jpeg-encoder` ((MIT or Apache-2.0) and IJG). This software is based in part on the work of the Independent JPEG Group.
