# Retro PC Restorations

Fan-made compatibility packs that get old, obscure PC games running properly on Windows 10/11, the way GOG does it: the game is left as it is, and what changes is everything around it.

> **No game files are distributed here.** Every pack patches *your own copy* of the game. The repo contains only patches, wrappers, configs, scripts and docs.

## Games

| Game | Year | Status | What the pack fixes | Download |
|---|---|---|---|---|
| [Handkerchief](games/handkerchief/) | 2000 | **v0.1** ✅ | Refuses to start on Windows NT/10/11 · "DirectDraw Init Failed" outside a folder named `HDKWIN` · black screen / tiny 640×480 fullscreen → sharp borderless fullscreen at native resolution | [Releases](https://github.com/Behdad47/retro-pc-restorations/releases) |

## How every pack works
- **Your copy, patched in place, reversibly.** The patcher checks every byte it will change against known values before writing anything, makes a backup first, and logs each action. `Uninstall.bat` puts everything back.
- **Compatibility fixes only:** OS/version checks, rendering, input, paths, config. Copy protection, CD-key and registration code are never touched.
- **One-click install:** download the game's pack from [Releases](https://github.com/Behdad47/retro-pc-restorations/releases), copy it into the game folder and run `Install.bat`. Each game's README has the details.
- **Documented:** each game folder has a `HANDOFF.md` with the full engineering log: what was found, what was tried, what failed and why.

## Repo layout
```
games/<game>/
  README.md     player-facing instructions
  HANDOFF.md    engineering log, findings, test results
  pack/         what players install (released as a zip)
  tools/        patchers, diagnostics, test launchers
  docs/         screenshots
docs/method.md  shared workflow and rules for every game
shared/         reusable tooling (grows as more games are added)
```

## Contributing
Bug reports with your Windows version, GPU and the pack's log file (`<game>-compat.log` / `hdk-compat.log` in the game folder) are very welcome. Please don't attach or link game files.

## Licence
Scripts and patches: [MIT](LICENSE). Bundled third-party wrappers keep their own licences (listed in each pack). All games and their assets belong to their respective owners; this project is not affiliated with them.
