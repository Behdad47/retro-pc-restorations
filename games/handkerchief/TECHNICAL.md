# Handkerchief — Technical Notes

What the compatibility pack changes and why. Applies to the North American retail release (`HDKWIN.EXE` v1.0.0.1, 803,328 bytes, PE timestamp 2000-01-15).

## The game
- 32-bit Windows, MSVC 5.0, Japanese resources with English strings. © OPUS Corp / ASK Co.; NA publisher Stealth Media Group / XSIV Games.
- **Graphics:** DirectDraw (IDirectDraw2), 640×480 at 8 bpp. Two display paths, chosen by a flag the game doesn't save between launches:
  - fullscreen: `SetCooperativeLevel(EXCLUSIVE|FULLSCREEN)`, `SetDisplayMode(640,480,…)`, flipping primary with one back buffer;
  - windowed: `DDSCL_NORMAL`, clipper, 640×480 off-screen surface at the desktop's colour depth.
  The game always starts in fullscreen.
- **Audio:** DirectSound, PCM WAV (`WAV\` 16-bit stereo, `WAV\8bit\` alternate music set). **Input:** DirectInput (loaded dynamically) and the WinMM joystick API. **Network:** DirectPlay + Winsock.
- **Data:** `BITMAP\*.BMP` (8-bit indexed, 640 px wide atlases; palette index 0 = transparent), `SYSTEM\*.HDK` (uncompressed stage data), `USER\USERnn.HDK` (save slots).
- **Registry:** the game stores no settings there. The pack writes nothing to the registry.
- `XSIVGA~1.AVI` is a publisher trailer the game never plays (no video APIs are imported).

## Fix 1: Windows NT refusal
The startup code calls the DirectX SDK's `GetDXVersion()`, then refuses to run when the platform is `VER_PLATFORM_WIN32_NT`. Windows 10/11 are NT.

```
00458405  cmp [ebp-4], 2        ; platform == WIN32_NT ?
00458410  75 0C  jne +0C        ; file offset 0x57810
00458412  push 6Ch              ; "This game will not run on Windows NT"
0045841E  cmp [ebp-8], 500h     ; DirectX >= 5 ? (passes on modern Windows)
```
**Patch:** file offset `0x57810`: `75` → `EB` (always skip the refusal). Checked against the signature `83 7D FC 02 59 59 BE 98 A3 4A 00 ?? 0C 6A 6C 8B CE` at `0x57805`.

## Fix 2: "DirectDraw Init Failed" outside a folder named HDKWIN
The retail EXE loads every asset through hardcoded relative paths like `../Hdkwin/bitmap/HDKCHRA0.BMP`, and builds save/stage paths as `%s/Hdkwin/User/…` with base `..`. So it only works when its own folder is literally named `HDKWIN`. Anywhere else the bitmaps aren't found and the game reports the misleading "DirectDraw Init Failed".

**Patch:** 20 path strings in `.data` rewritten in place (same slot length, NUL-padded): `../Hdkwin/` → `./`, `%s/Hdkwin/` → `%s/`, base `..` → `.`. 507 bytes in total. The full table (offset, original hex, fixed hex) is in [`tools/data/pathfix.json`](tools/data/pathfix.json). Patched result SHA-256: `3deeb9b18ac2f6ee7b4af4769d1499fdfe0bde8de44482b57ab4bf6196617b76`.

## Patcher behaviour
Both `pack/HDK-Patch.ps1` and `tools/hdk_patch.py`:
1. Require size 803,328 and the Fix 1 signature.
2. For every change, accept either the original or the already-fixed bytes. Anything else aborts with nothing written.
3. Plan all changes, back up to `HDKWIN.EXE.bak` (once), write, then log the resulting SHA-256.
4. Uninstall restores the backup and removes the wrapper files.

## Display wrapper
cnc-ddraw 7.1.0.0 with this `[hdkwin]` section:
```
renderer=gdi        windowed=true    fullscreen=true    maintas=true   aspect_ratio=4:3
minfps=-2           nonexclusive=true singlecpu=true    maxgameticks=0
toggle_borderless=true   keytogglefullscreen2=0x7A (F11)   fix_alt_key_stuck=true
```

| Setup | Windowed | Upscaled fullscreen | Alt-tab | Menus |
|---|---|---|---|---|
| cnc-ddraw `gdi` **(default)** | ✔ | ✔ | ✔ | upscaled |
| cnc-ddraw `auto` / `opengl` / `direct3d9` | ✔ | **black screen** | — | — |
| No wrapper (native DirectDraw) | ✔ | 640×480 mode switch only | — | — |
| DDrawCompat v0.7.2 (fallback in `pack/alt/`) | ✔ | ✔ | **freezes** | stay 640×480 |

## Known issues
- In fullscreen, the game's native Win32 menu bar (File / Option / About) isn't clickable, because Windows hit-tests it in screen space, which the 4:3 scaling doesn't map. Workarounds: Alt+click, Alt+F / Alt+O, or F11 to a window.
- Gamepad and network play are untested.
- The fully stock path (byte `75` present) has been verified on simulated copies only. Every retail copy examined already had byte `EB`.
