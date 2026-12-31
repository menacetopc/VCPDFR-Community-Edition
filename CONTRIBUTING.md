# Contributing

Bug reports, ideas for calls and code are welcome.

- **Report a bug:** open an [issue](https://github.com/menacetopc/VCPDFR-Community-Edition/issues) with your build, the version of the mod, the steps to reproduce it and your `vise.log`. The line with `health:` is the most helpful one. Remove personal details and paths first.
- **Make your own calls:** you do not need to change VCPDFR for that. See [docs/API.md](docs/API.md).
- **Change the code:** start with [AGENTS.md](AGENTS.md) and [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), then open a pull request. GitHub builds and tests it.

## Building on your own computer

You need Windows, Visual Studio Build Tools (C++), Rust, Python 3 and from the [VISE releases](https://github.com/letilav0/VISE/releases) the Developer SDK and the Runner Bundle, both unpacked.

```powershell
.\tools\build-plugins.ps1 -Installer -Sdk <SDK folder>
```

```powershell
.\tools\verifier.ps1 -Sdk <SDK folder> -Vise <Runner Bundle folder>
```

For the launcher, save the zipped Runner Bundle as `installer/vise-bundle.zip`, then:

```powershell
.\installer\build-installer.ps1
```

`verifier.ps1 -Filtre radio` runs only the tests with that word in their name.

## Installing by hand

1. Install VISE for your build with `Install-VISE.cmd` from the Runner Bundle.
2. Delete `leonida_dispatch.luau`, the folders `leonida_dispatch` and `lib/leonida_dispatch` in `scripts/` and all `leonida_*.asi` in `plugins/`. Rename `scripts/.data/leonida_dispatch.json` to `vcpdfr.json` to keep your career.
3. Copy the contents of `scripts/` into the `scripts` folder of your build, and the three `vcpdfr_*.asi` files into `plugins`. You find them under Actions, in the last successful run, as `plugins`.
4. Set `enable_overlay = true`, `max_source_bytes = 262144` and `tick_hz = 144` in the section `[vise]` of `vise.ini`.
5. Start the game. `vcpdfr: loaded` and `health:` in `vise.log` show that everything runs.

The code is licensed under [GPL-3.0](LICENSE).
