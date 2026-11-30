# Handkerchief — Compatibility Pack for Windows 10/11

Fan-made patch to get **Handkerchief** (OPUS Corp / ASK Co., 2000; North America: Stealth Media Group / XSIV Games) running on modern Windows.

> **No game files are included.** You need your own copy of the game (retail v1.0.0.1, `HDKWIN.EXE` 803,328 bytes). This pack fixes compatibility only. It does not touch the game's trial/registration system.

## What it fixes
| Problem on modern Windows | Fix |
|---|---|
| Game refuses to start: "This game will not run on Windows NT" (Win10/11 are NT) | One-byte patch to `HDKWIN.EXE` (offset `0x57810`, `75` → `EB`). Backup made automatically. |
| "DirectDraw Init Failed" when the game folder isn't named `HDKWIN` (the retail EXE loads assets from `../Hdkwin/…`) | Rewrites 20 asset-path strings to `./…` so the game runs from any folder name. Verified byte-identical to a known-good fixed EXE. |
| 256-colour DirectDraw: black screen when scaled, or a tiny 640×480 fullscreen | [cnc-ddraw](https://github.com/FunkyFr3sh/cnc-ddraw) wrapper (GDI renderer): borderless fullscreen at your monitor's resolution, 4:3 kept. [DDrawCompat](https://github.com/narzoul/DDrawCompat) is included as a tested alternative. |

![Handkerchief running at 1920×1080 on Windows 11](docs/test8-ddrawcompat-1080p.png)

## Install
1. Download `handkerchief-pack-v0.1.zip` from the repo's [Releases](https://github.com/Behdad47/retro-pc-restorations/releases) (or use this folder's `pack/`) and extract everything into your game folder (the one with `HDKWIN.EXE`).
2. Double-click **`Install.bat`**.
3. Run `HDKWIN.EXE`. It opens in fullscreen at your monitor's resolution.
4. **Alt+Enter** (or **F11**) switches between a window and fullscreen. Use this rather than the game's own *Option → Toggle Display Mode*, which isn't needed (and isn't saved between launches).

Every action is logged to `hdk-compat.log` in the game folder.
To undo everything, double-click **`Uninstall.bat`**: it restores `HDKWIN.EXE.bak` (made before the first change) and removes the wrapper.

The patcher checks every byte it will change before writing anything. Fixes already present are skipped, and an EXE it doesn't recognise is left untouched.

**Linux / Wine / macOS:** `python3 tools/hdk_patch.py path/to/HDKWIN.EXE`, then use the wrapper DLL with `WINEDLLOVERRIDES="ddraw=n,b"`.

## Tweaking display
Edit `ddraw.ini` (or run `cnc-ddraw config.exe` from the cnc-ddraw release):
- `windowed=true` + `fullscreen=false` → plain window
- `boxing=true` → integer scaling (sharpest pixels)
- Keep `renderer=gdi`. With this game, the `auto`/`opengl`/`direct3d9` renderers show a **black screen** when scaling (tested), so the pack doesn't ship cnc-ddraw's shader files.
- Still black? Use the alternative wrapper in `pack/alt/DDrawCompat/` (see its README.txt).

## Known issues
- **Menu bar clicks in fullscreen:** the game's File / Option / About bar is a standard Windows menu. In scaled-up fullscreen, plain clicks on it miss. Use any of these instead:
  - hold **Alt** and click the menu item,
  - press **Alt+F** (File) or **Alt+O** (Option) on the keyboard,
  - or press **F11** to drop to a window, change settings, then press F11 again.
- Gamepad support is untested.

## Notes
- **Network play** uses DirectPlay. Windows will offer to install the "DirectPlay" legacy component the first time; accept it. Single-player doesn't need it.
- The pack needs no admin rights and writes nothing to the registry. The game itself doesn't save display settings between launches (it always starts fullscreen).
- `XSIVGA~1.AVI` is a publisher trailer that the game never plays. It's safe to ignore.
- `WAV\8bit\` holds an alternate 8-bit mono music set the game can load instead of the 16-bit stereo one.

## Credits & licenses
- Pack scripts: MIT (see `LICENSE`).
- cnc-ddraw 7.1.0.0 © FunkyFr3sh, MIT (`pack/LICENSE-cnc-ddraw.txt`).
- DDrawCompat v0.7.2 © narzoul, 0BSD (`pack/alt/DDrawCompat/LICENSE-DDrawCompat.txt`).
- `tools/diag/`: the renderer test launchers used during development (copy into the game folder as `diag\` to use). `tools/test/`: clean-install/uninstall launchers (`Test-CleanInstall.bat "<game folder>"`). `tools/data/pathfix.json`: the 20 path-string patches as offset/old/new hex.
- Handkerchief © 1999–2000 OPUS Corp / ASK Co., Ltd. All rights belong to their owners. This project is not affiliated with them.
