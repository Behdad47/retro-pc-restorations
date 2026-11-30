# Handkerchief Compatibility Pack — Project Handoff

> **Repo note:** this log was written while the project lived at `Handkerchief\hdk-compat\` on the maintainer's PC. In the repo it's `games/handkerchief/`, and `notes/pathfix.json` is `tools/data/pathfix.json`. Windows paths below refer to that PC.

Living log for the Handkerchief (OPUS Corp / ASK, 2000; NA: Stealth Media Group / XSIV Games) modern-Windows restoration.
**Scope:** compatibility patches/wrappers/launcher only. **No game files are distributed** — users supply their own copy.

## Status at a glance
| Area | Status |
|---|---|
| File analysis | Done |
| NT version check | Done (1-byte patch, already present in reference EXE) |
| Registry mapping | Done (HKCU, no fix needed) |
| Compatibility pack | **v0.1 released** (`handkerchief-v0.1.0`): NT fix + folder-name path fix + cnc-ddraw (GDI, Alt+Enter/F11) + DDrawCompat fallback |
| Testing on real PC | Install ✔, windowed ✔, 1080p fullscreen ✔ (Tests 7 & 8), audio/controls ✔ |

## Reference copy
- Location (Behdad's PC): `C:\Users\Behdad\Desktop\Shared\Handkerchief\HDKWIN`
- `HDKWIN.EXE` — 803,328 bytes, v1.0.0.1, PE timestamp 2000-01-15
  - SHA-256 `3deeb9b18ac2f6ee7b4af4769d1499fdfe0bde8de44482b57ab4bf6196617b76`
  - MD5 `69e0a01fb9df79498e8c642dc26415bb`
- The patcher must refuse any EXE that doesn't match this hash (other versions/regions not supported yet).

## Ground rules
- Never commit game assets (EXE, BMP, WAV, AVI, HDK) to the repo.
- Patches only fix compatibility (OS version check, rendering, paths, registry). The trial/registration system is left untouched.
- Original files are never edited in place; the patcher writes a backup first.

## Technical findings (from analysis, 2026-11-01)
- PE32 GUI, MSVC linker 5.0, Japanese resource language (0x11) with English strings included.
- APIs: DirectDraw (`DirectDrawCreate`, IDirectDraw2), DirectSound (`DirectSoundCreate` by ordinal), DirectInput (loaded dynamically), DirectPlay (`DPLAYX` ordinal 4) + Winsock for network play, WinMM joystick.
- Graphics: 8-bit palettized; all BMPs 640 wide, 256 colours → 640×480×8 fullscreen.
- Audio: PCM WAV. `WAV/` = 16-bit stereo music, `WAV/8bit/` = 8-bit mono fallback.
- Data: `SYSTEM/*.HDK` stage files, uncompressed (header `FLUG_0 CFListStage`); `USER/USERnn.HDK` = save slots.
- Paths are relative (`./bitmap/`, `./wav/`) → working directory must be the game folder.
- Registry key string: `\Software\OpusCorp\Handkerchief\release`; also `\SOFTWARE\Microsoft\DirectPlay\Applications` (DirectPlay lobby registration).
- String 108: "This game will not run on Windows NT" → explicit NT refusal; Win10/11 are NT.
- Contains trial/registration logic (strings 158–171). Out of scope; not touched.
- Housekeeping: `Thumbs.db` junk; `XSIVGA~1.AVI` is an 8.3 short name (original long name TBD); WAVs re-dated 2016 (copy was repacked at some point).

## Step log
| # | Date | Step | Result |
|---|---|---|---|
| 1 | 2026-11-01 | Folder access granted to `...\Shared\Handkerchief`; listed full tree (BITMAP, SYSTEM, USER, WAV, WAV/8bit, AVI) | OK |
| 2 | 2026-11-01 | Staged EXE + sample HDK/BMP/WAV into workspace; `file`, pefile import/resource/string-table dump | Findings above |
| 3 | 2026-11-01 | Created project `hdk-compat/` (pack/, tools/, notes/) + this HANDOFF.md; hashed EXE | OK |
| 4 | 2026-11-01 | Wrote `tools/xref.py` (capstone); located `GetVersionExA` at VA 0x414802 inside stock DX SDK `GetDXVersion()` (VA 0x4147d7, via ILT thunk 0x404313) | OK |
| 5 | 2026-11-01 | Found the OS gate in the caller at VA 0x4583ef (see "NT check" below). **Byte at file offset 0x57810 is already `EB`, so this EXE was patched before (probably the 2016 mtime)** | Important |
| 6 | 2026-11-01 | Traced `GetDXVersion` NT branch: NT major >4 → reports DX 0x501, which passes the `>= 0x500` check. Win9x branch (used under Win98 compat mode) reports 0x501 for build >0x549 | No DX patch needed |

### NT check (detail)
```
VA 00458400  call GetDXVersion(&dxver,&platform)
VA 00458405  cmp  [ebp-4], 2            ; platform == VER_PLATFORM_WIN32_NT ?
VA 00458410  75 0C  jne +0x0C           ; stock: skip error if NOT NT   <- file offset 0x57810
VA 00458412  push 0x6C ; ShowMsg(108)   ; "This game will not run on Windows NT"
VA 0045841e  cmp  [ebp-8], 0x500        ; DirectX >= 5 ?
VA 00458427  push 0x6A ; ShowMsg(106)   ; "DirectX is out of date"
```
- Fix: file offset **0x57810: `75` → `EB`** (always skip the NT error). Equivalent alternative without patching: Windows 98 compatibility mode (the shim reports platform 1, build 2222).
- Signature to verify before patching (file offset 0x57805): `83 7D FC 02 59 59 BE 98 A3 4A 00 ?? 0C 6A 6C 8B CE`.
- **Because the reference EXE is already modified, a whole-file hash check can't identify "retail" EXEs.** The patcher checks this byte signature instead, and accepts `75` (stock) or `EB` (already patched).
- Unknown whether the earlier modification changed anything else. Test the patcher on a pristine retail EXE if one turns up.

| 7 | 2026-11-01 | Registry map: scanned every `Reg*` call site (table below) | No registry fix required |

### Registry usage
| Hive | Key | Use | Modern-Windows impact |
|---|---|---|---|
| HKCU | `Software\OpusCorp\Handkerchief\release` | Settings (create/set/query/delete value, delete key) | None (per-user, no admin needed) |
| HKLM | `SOFTWARE\Microsoft\DirectPlay\Applications\<name>` | DirectPlay lobby registration: `CurrentDirectory`, `Path`, `File`, `Guid` | Without admin, UAC virtualizes the write, so lobby launch won't see it. In-game Host/Join is unaffected. Optional elevated `.reg`/script later if needed. |

| 8 | 2026-11-01 | AVI check: the EXE imports no video APIs (no MSVFW/AVIFile/MCI) and doesn't reference the AVI name, so `XSIVGA~1.AVI` is a CD trailer the game never plays | No action |
| 9 | 2026-11-01 | Downloaded cnc-ddraw **7.1.0.0** (git 541b5de) release zip from GitHub. zip SHA-256 `0b13ab89…b908`, `ddraw.dll` SHA-256 `85e0f7d5…03a9`. MIT licence | OK |
| 10 | 2026-11-01 | Wrote `pack/HDK-Patch.ps1` (signature check → backup → byte patch → wrapper copy → log; `-Uninstall`, `-SkipWrapper`), `Install.bat`, `Uninstall.bat`, `tools/hdk_patch.py` (cross-platform) | OK |
| 11 | 2026-11-01 | Tuned `pack/ddraw.ini`: `fullscreen=true` + `windowed=true` (borderless), `maintas=true`, `aspect_ratio=4:3`; added `[hdkwin]` section (`maxgameticks=0`, `nonexclusive=true`, `singlecpu=true`) | Needs real-PC test |
| 12 | 2026-11-01 | Tested `hdk_patch.py` in workspace: stock-style copy → patched result is byte-identical to the reference EXE; revert restores; already-patched → no-op; random file → refused (exit 1). No PowerShell in the workspace, so the `.ps1` is **untested until the PC run** | Python OK |
| 13 | 2026-11-01 | Wrote README.md, LICENSE (MIT), .gitignore (blocks EXE/HDK/BMP/WAV/AVI, except cnc-ddraw's config exe if added) | OK |

| 14 | 2026-11-01 | Copied project to PC: `Shared\Handkerchief\hdk-compat\`; copied pack contents into `HDKWIN\` for live test | OK |
| 15 | 2026-11-01 | Computer use granted (File Explorer, cmd, PowerShell at click tier). The game EXE can't be allowlisted (not an installed app), so its window is masked in screenshots | Limitation |
| 16 | 2026-11-01 | **Bug 1:** `Install.bat` passed `"%~dp0"` ending in `\`; `\"` escaped the closing quote, so PowerShell got a path with a stray `"` (`Test-Path: Illegal characters`). Fix: strip trailing `\` in both .bat files, and Trim quotes/slashes in the .ps1 | Fixed |
| 17 | 2026-11-01 | **Bug 2 (pre-empted):** with the pack inside the game folder, Copy-Item would copy files onto themselves. Fix: detect PackDir == GameDir and verify instead of copying | Fixed |
| 18 | 2026-11-01 | Re-ran Install.bat on PC: logged SHA-256, "NT check already disabled (byte 0xEB)", ddraw.dll/ini present, "Install complete" | Pass |
| 19 | 2026-11-01 | Launched HDKWIN.EXE (an earlier mis-click opened HDK-Patch.ps1 in Notepad because the new log file shifted the rows; harmless). Game window went borderless fullscreen with no error dialog; still running after 25 s+ | Pass (masked) |

| 20 | 2026-11-01 01:45 | **Behdad reports: stuck on a black screen** (borderless fullscreen, renderer=auto) | FAIL |
| 21 | 2026-11-01 | Test 2 config pushed to `HDKWIN\ddraw.ini` `[hdkwin]`: `windowed=true`, `fullscreen=false`, `renderer=gdi`, `minfps=-2` (force full redraw). Goal: separate "renderer can't present" from "hidden dialog behind the surface" | Awaiting result |

| 22 | 2026-11-01 01:48 | Behdad: **music plays** (game loop alive, title waiting for Enter) but the screen is still black. `ddraw.ini` mtime unchanged since the push, so the running game is probably still the first launch on the old config | Rendering-only fault |
| 23 | 2026-11-01 | Disassembled DD init (VA 0x40d630). Two paths, chosen by flag `[this+0x24]`: **Fullscreen** = `SetCooperativeLevel(0x11 EXCLUSIVE|FULLSCREEN)`, `SetDisplayMode(640,480,bpp)` with retry at 8 bpp, primary `caps 0x218` (PRIMARY|FLIP|COMPLEX) + 1 back buffer, palette. **Windowed** = `SetCooperativeLevel(8 NORMAL)`, primary + clipper + 640×480 OFFSCREENPLAIN at *desktop* bpp (from `GetDeviceCaps(BITSPIXEL)`). The 0x40e3c0 `StretchBlt` is the stock SDK `DDCopyBitmap` (BMP → surface), so that part is benign | Info |
| 24 | 2026-11-01 | Added `pack/diag/Test-1..4.bat` + presets: each kills HDKWIN, swaps `ddraw.ini` (or disables the wrapper by renaming it to `ddraw.dll.off`), logs to `hdk-compat.log`, relaunches. 1 = GDI, 2 = OpenGL, 3 = D3D9, 4 = native Windows DirectDraw. Pushed to `HDKWIN\diag\` | Awaiting results |

| 25 | 2026-11-01 02:05 | Behdad: **Tests 1–4 all show a picture** (GDI, OpenGL, D3D9 and native). All start windowed; switching to fullscreen gives a very low resolution (real 640×480 mode, no upscaling) | PASS (display) |
| 26 | 2026-11-01 | Conclusion: the saved HKCU settings select the game's **own windowed mode**, which renders fine everywhere. The first black screen came from the original `windowed=true`+`fullscreen=true` (borderless upscaled) + `renderer=auto` combination, without `minfps=-2`; which of those two triggered it is still unproven (see Test 6). The low-res fullscreen is a real 640×480 mode change | Root cause narrowed |
| 27 | 2026-11-01 | New presets: **Test 5** (shipping default) = start windowed, `toggle_upscaled=true`, so Alt+Enter goes to upscaled fullscreen at native res; `renderer=auto`, `minfps=-2`, 4:3 kept. **Test 6** = start borderless upscaled (`fullscreen=true`) with `minfps=-2`, to check whether `minfps` alone fixes the original black screen. `pack/ddraw.ini` = preset 5 | Awaiting results |

| 28 | 2026-11-01 02:09 | Behdad: **Test 5 works windowed; Alt+Enter (upscaled) → black. Test 6 (borderless upscaled) → black.** Tests 1–4 played fine; **audio and controls match the original experience** | Upscaling of game's *windowed* path = black |
| 29 | 2026-11-01 | Hypothesis: in windowed mode (DDSCL_NORMAL + clipper) the game computes its Blt destination from its own window/client rect. When cnc-ddraw stretches the window, that rect no longer matches the 640×480 primary, so it draws off-canvas. Exclusive-fullscreen games are cnc-ddraw's best-supported case | Hypothesis |
| 30 | 2026-11-01 | Menu resources dumped: the game has **Option → Toggle Display Mode** (cmd 40064) in menus 1502/1504/1505, which flips the `[this+0x24]` path. Also found the devs' **internal map editor** menu (1503, Japanese: layers, collision, FLUG objects, palette/memory dump to `debuglog.txt`) left in the retail EXE | Info / curiosity |
| 31 | 2026-11-01 | Next test: Test 1 (windowed) → in-game Option → Toggle Display Mode → exit, so the game saves fullscreen to HKCU → run Test 6 (borderless upscaled) | Awaiting result |

| 32 | 2026-11-01 02:12 | Behdad: after Option → Toggle Display Mode + exit, **Test 6 still black**. So cnc-ddraw upscaling (renderer=auto) is black for *both* of the game's display paths | FAIL |
| 33 | 2026-11-01 | Downloaded **DDrawCompat v0.7.2** (narzoul, 0BSD; zip SHA-256 `a932a4dc…7b39`, ddraw.dll `94895cf6…75a3`). Defaults `DisplayResolution=desktop`, `FullscreenMode=borderless` upscale the game's own 640×480 fullscreen. Writes `DDrawCompat-HDKWIN.log`, which can be read back for diagnosis | OK |
| 34 | 2026-11-01 | Restructured diag: wrapper DLLs live in `diag\cnc\` and `diag\ddrawcompat\`; every Test-*.bat now copies the right DLL explicitly (and removes the other wrapper's ini). New **Test 7** = cnc-ddraw borderless upscaled with `renderer=gdi`; **Test 8** = DDrawCompat. Pushed | Awaiting results |

| 35 | 2026-11-01 02:15 | **Test 8 (DDrawCompat) WORKS**: Behdad's screenshot shows 1920×1080 output, 4:3 pillarboxed, correct colours (stage 1, HUD, sprites, parallax sky). Saved as `docs/test8-ddrawcompat-1080p.png` | **PASS** |
| 36 | 2026-11-01 02:15 | **Test 7 (cnc-ddraw, renderer=gdi, borderless upscaled) WORKS**, identical to Test 8 (per Behdad) | **PASS** |
| 37 | 2026-11-01 | **Decision:** ship cnc-ddraw + `renderer=gdi` as default (small, Alt+Enter toggle, one ini). DDrawCompat shipped as tested fallback in `pack/alt/DDrawCompat/`. Behdad can veto | Decided (pending confirmation) |
| 38 | 2026-11-01 | `pack/ddraw.ini` `[hdkwin]` = Test 7 preset. Moved `pack/diag/` → `tools/diag/` (dev only, not shipped). README updated (Toggle Display Mode step, renderer warning, DDrawCompat fallback, screenshot, credits) | OK |

| 39 | 2026-11-01 02:22 | Behdad: **DDrawCompat (T8): alt-tab freezes the game; menus/dialogs stay at 640×480.** **cnc-ddraw/GDI (T7): alt-tab OK, menus upscaled, but Alt+Enter doesn't leave fullscreen.** Game itself fine. Gamepad not tested | T7 confirmed as base; DDrawCompat demoted |
| 40 | 2026-11-01 | Fix for T7 toggle: in `[hdkwin]` added `toggle_borderless=true` (Alt+Enter = borderless ↔ window; the cnc-ddraw default targets exclusive fullscreen), `keytogglefullscreen2=0x7A` (**F11** single-key toggle, since the game's Win32 menu bar may eat Alt), `fix_alt_key_stuck=true` | Fix |
| 41 | 2026-11-01 | Mistake caught: the first two edit attempts inserted keys into the global `[ddraw]` section (the regex matched "[hdkwin]" in my header comment), leaving duplicates. **Regenerated `pack/ddraw.ini` from the vendor original + one clean `[hdkwin]` block**; diff verified (only header comment + appended section) | Fixed |
| 42 | 2026-11-01 | Pushed **Test 9** (`diag\Test-9-final.bat` = shipping config) to `HDKWIN\diag\` | Awaiting result |

| 43 | 2026-11-01 02:27 | Behdad: **Test 9 passes**: Alt+Enter and F11 both toggle window ↔ fullscreen | **PASS** |
| 44 | 2026-11-01 | Behdad: in fullscreen the game's Win32 menu bar (File/Option/About) can't be clicked; it works with Alt held, and works normally in windowed mode. Cause: Windows hit-tests the native menu bar in screen space, which the 4:3 scaling doesn't map. Documented as a **known issue** in README with workarounds (Alt+click, Alt+F/Alt+O, F11). Not fixed in the wrapper | Known issue |

| 45 | 2026-11-01 02:30 | Behdad: save/load fine. Agreed: auto-set fullscreen (item 2). GitHub repo (item 3) on hold. New request: texture remaster options | Info |
| 46 | 2026-11-01 | Registry RE for display mode: one settings helper `RegIO(write,name,buf,size)` (VA 0x458266, REG_SZ, HKCU). **Only caller value = `userID`** (licence registration; not analysed further, out of scope) | No display-mode value in registry |
| 47 | 2026-11-01 | Listed HDKWIN recursively: no game file changed after the 02:12 Toggle Display Mode (USER01.HDK still 2016). **The display mode isn't persisted; the game starts in its exclusive-fullscreen path every launch.** | Item 2 needs no installer step |
| 48 | 2026-11-01 | **Correction to steps 29/31:** the black screen was caused by cnc-ddraw `renderer=auto` (T5/T6) vs `gdi` (T7/T9) in borderless upscaling, not by the game's display path. In T1–4 the "window" was cnc-ddraw windowing the game's fullscreen path. README install steps fixed (Toggle Display Mode step removed) | Corrected |

| 49 | 2026-11-01 02:40 | Behdad: cleanup first, then the clean-install test (he's locating a clean copy) | Info |
| 50 | 2026-11-01 | **Shaders dropped from the pack** (GDI ignores them; GPU renderers black-screen). `HDK-Patch.ps1` no longer copies `Shaders\`; uninstall still removes one marked by an older version. README updated | OK |
| 51 | 2026-11-01 | Added `tools/cleanup-test-files.bat` (moves `diag\`, `Shaders\`, DDrawCompat log/ini, `.off`/`.old` files into `_to_delete\`; deletes nothing). Ran it in `HDKWIN\` via Explorer: moved `diag\`, `Shaders\`, `DDrawCompat-HDKWIN.log`. Updated `HDKWIN\HDK-Patch.ps1` to the current version | OK |
| 52 | 2026-11-01 | Leftovers for Behdad to delete by hand: `HDKWIN\_to_delete\`, `HDKWIN\cleanup-test-files.bat`, and the stale `hdk-compat\pack\Shaders\` folder in the project copy (no longer part of the pack) | Pending (manual) |

| 53 | 2026-11-30 | README fix: removed the claim that settings live in HKCU (only the registration value does, step 46). Created the claude.ai project "Game Restoration / Reworks" with custom instructions (rules, workflow and lessons from this project). Uploaded HANDOFF.md + README.md to the project. Found the PC copy of HANDOFF.md missing steps 49–52 (the 11-01 sync ran in parallel with the edit and pushed the older file); re-synced | OK |

| 54 | 2026-11-30 | Behdad provided `Handkerchief\Handkerchief Clean Copy\Handkerchief`. Its HDKWIN.EXE (dated 2000-05-03, SHA-256 `da76ca66…c08d`) is **also NT-patched already** (`EB` at 0x57810) and differs from the reference EXE only in 507 bytes of `.data` (6 runs, 0x7ac83–0xa5253; same PE timestamp). Not analysed further (may be registration data, out of scope). **Still no stock retail EXE available**; the `75`→`EB` path is only covered by the Python test (step 12) | Info |
| 55 | 2026-11-30 | Added `tools/test/Test-CleanInstall.bat` / `Test-CleanUninstall.bat` (call the pack's Install/Uninstall.bat with the clean-copy path, which has spaces on purpose) | OK |
| 56 | 2026-11-30 | Clean install #1 from the separate pack folder: path with spaces and `..` resolved, signature OK, "already patched", ddraw.dll/ini copied. **But it also logged "Installed Shaders\"**, so the PC's `pack\HDK-Patch.ps1` was stale. Cause: on 11-01 the PC sync ran in the same parallel batch as the edit and pushed the old file (same race as step 53). Hash audit of all 10 pack files on PC vs source: 2 stale (`HDK-Patch.ps1`, `alt\DDrawCompat\README.txt`). Both re-pushed **sequentially** and verified by reading back the hash | Bug found + fixed |
| 57 | 2026-11-30 | Uninstall test (current script): "No backup found; EXE left unchanged" (correct for a pre-patched EXE), removed ddraw.dll, ddraw.ini and the legacy `Shaders\` (marker path works). Second run is a clean no-op. Folder back to original + `hdk-compat.log`; EXE timestamp untouched | **PASS** |
| 58 | 2026-11-30 | Clean install #2 (fixed script): only ddraw.dll + ddraw.ini installed, no Shaders | **PASS** (game launch on clean copy: awaiting Behdad) |
| 59 | 2026-11-30 | **Root cause corrected (supersedes the "parallel batch" explanation in steps 53/56):** the HANDOFF.md re-push after step 58 also landed stale (PC kept the 15:00 version, 22,412 B), even though it was committed alone. `device_commit_files` reuses a cached upload when the **same source path** is committed again within a session; committing from a uniquely named copy (`outputs/sync/HANDOFF.step59.md`) wrote the right file (24,315 B). **Rule: commit each sync from a new, uniquely named staged file, then read back and compare size/hash.** README.md verified OK (3,650 B, md5 `1e69cf74`) | Lesson |

| 60 | 2026-11-30 16:36 | Behdad launched the clean copy: **"DirectDraw Init Failed."** (string 116) | FAIL |
| 61 | 2026-11-30 | Traced: msg 116 is shown after either window/DD init (0x40d499) or bitmap loading (0x40e859) fails. The 507 differing `.data` bytes are **all asset-path strings**: the clean EXE loads `../Hdkwin/bitmap/…`, `../hdkwin/wav/…`, `%s/Hdkwin/User|System/…` with base `..`, so the **retail EXE only works from a folder named HDKWIN**. The clean copy lives in `…\Handkerchief`, so the bitmaps aren't found and it reports "DirectDraw Init Failed". The 2016 modification of the reference EXE was this path fix plus the NT byte: **not** registration data (correction to step 54's caution) | Root cause |
| 62 | 2026-11-30 | New fix: 20 string rewrites (`../Hdkwin/` → `./`, `%s/Hdkwin/` → `%s/`, base `..` → `.`; same slot length, NUL-padded). The first attempt missed the `..` base string (1 byte off, caught by comparing hashes). With it, clean EXE + fix is **byte-identical to the known-good EXE** (SHA-256 `3deeb9b1…7b76`). Table stored in `notes/pathfix.json` | Fix built |
| 63 | 2026-11-30 | Both patchers now plan every change (NT byte + 20 path strings), verify old-or-new bytes for each, write only if all pass, back up before the first write, and log the resulting SHA-256. Python matches | Implemented |
| 64 | 2026-11-30 | Installed PowerShell 7.4.6 in the workspace and ran the .ps1 test matrix on EXE copies: A clean → known-good + .bak ✔; B already patched → untouched ✔; C stock-like (75) → known-good ✔ (**first test of the 75→EB path in the .ps1**); D NT-only → ✔; E corrupted string → aborts, no write, no .bak ✔; F uninstall → restores the clean EXE from .bak ✔. Python patcher: same results | **PASS** |
| 65 | 2026-11-30 | README: new fix row + "checks every byte before writing" note. Pushed .ps1/.py/README via unique staged names, hashes verified on PC (`43ddb43e`, `9f86b9ba`, `82841528`) | OK |
| 66 | 2026-11-30 | Re-ran Test-CleanInstall on the PC: backup written, "Rewrote 20 asset-path strings", patched SHA-256 = known-good `3DEEB9B1…7B76`, wrapper installed (existing ddraw.ini kept as ddraw.ini.old) | **PASS** (launch: awaiting Behdad) |

| 67 | 2026-11-30 16:42 | Behdad: clean copy (folder `Handkerchief`, not `HDKWIN`) **launches and plays fine** with the patched EXE + cnc-ddraw/GDI. Clean-install test complete | **PASS** |

| 68 | 2026-11-30 | Published series repo **github.com/Behdad47/retro-pc-restorations** (public). Layout: root README (games table), docs/method.md, shared/, games/handkerchief/ (this project). Release zip `handkerchief-pack-v0.1.zip` (1,329,557 B, SHA-256 `44a7232b…d579`) tested as a player would (extract into a game folder with spaces, install, result = known-good EXE). Tag push refused by the session's git proxy, so the release + tag are created via the GitHub web UI | OK |

| 69 | 2026-11-30 | **Release published** by Behdad via web UI: tag `handkerchief-v0.1.0` (→ `main` @ 6e4f42f), title "Handkerchief - Compatibility Pack v0.1", asset `handkerchief-pack-v0.1.zip` 1,329,557 B (verified via API). Tag convention for the series: `<game>-vMAJOR.MINOR.PATCH`. **Project parked** at v0.1; Behdad moving on to other games | **DONE** |

### Black-screen triage plan
1. Test 2 (current): windowed + GDI + forced redraw.
2. If still black: `renderer=opengl`, then `direct3d9`; try `fixchilds=0`/`3`, `hook_peekmessage=true`.
3. If still black: A/B with no wrapper (rename `ddraw.dll` → `ddraw.dll.off`) to see whether the game itself is stalling (e.g. waiting on DirectPlay/DirectSound, or a "Press any key" title that needs input).
4. Alternatives: DDrawCompat or dgVoodoo2 instead of cnc-ddraw.

## Test matrix (fill in during play-testing)
| Check | Result |
|---|---|
| Starts without NT/DirectX error | Pass |
| Picture in windowed mode (all renderers + native) | Pass (Tests 1–4) |
| Upscaled fullscreen | Pass with cnc-ddraw `gdi` (T7) and DDrawCompat (T8); **black** with cnc-ddraw auto/OpenGL/D3D9 (T5 Alt+Enter, T6) |
| Title/menu colours correct (no palette corruption) | Pass (screenshot) |
| Fullscreen 4:3 pillarboxed, sharp | Pass (screenshot) |
| Alt+Enter → windowed | Pass (T9), F11 too |
| Music (16-bit) + SFX play | Pass (Behdad: matches original) |
| Keyboard/gamepad input | Pass, keyboard (Behdad: matches original); gamepad untested |
| Game speed normal (not too fast) | ? (if too fast: `maxgameticks=60` in `[hdkwin]`) |
| Save/load (USER01.HDK) | ? |
| Exit cleanly | ? |
| Alt-tab | Pass with cnc-ddraw (T7/T9); freezes with DDrawCompat (T8) |
| Menu bar clicks in fullscreen | Known issue: needs Alt+click / Alt+F / Alt+O / F11 |
| Uninstall.bat restores EXE + removes wrapper | Pass: pre-patched EXE on PC (57); `.bak` restore tested on copies (64F) |
| Runs from a folder not named HDKWIN | Fixed by path patch (61–66) |
| Network play (DirectPlay prompt) | Not tested |

## Texture remaster (research, 2026-11-01)
| # | Step | Result |
|---|---|---|
| T1 | Staged all 19 BMPs; analysed size/palette/colour usage | Table below |
| T2 | Findings: every BMP is 8-bit indexed. **Sprite/map/effect atlases (CHRA0–D0, EFF00, MAPA0/B0, MPE00) share one 256-colour palette** (md5 `c24d6ccb`); UI sheets (CON00, SYS00) share another (`020f0497`). Skies, title and logos are 16-colour with their own palettes (the game probably loads them into reserved palette slots). **Index 0 = black = transparent colour key** on the atlases (26–70% of pixels). All atlases are 640 px wide; sprite rects live in the HDK data/code, so **dimensions must not change** for the stock engine | Constraints |
| T3 | Engine renders at a fixed 640×480 (step 23), so higher-res BMPs **can't** be dropped in. Paths: (A) same-size repaint in the same palette, drop-in; (B) custom DirectDraw wrapper that renders at N× internally and swaps in HD atlases per surface (cnc-ddraw fork, MIT); (C) source port/reimplementation | Options presented to Behdad |
| T4 | Legal: upscaled art is a derivative of OPUS/ASK art. Distribute the **pipeline/scripts** that build HD assets from the user's own copy, not the images | Recommendation |

| File | Size | Palette | Colours |
|---|---|---|---|
| HDKCHRA0/B0/C0/D0 | 640×1152/1392/1256/440 | shared `c24d6ccb` | 130–182 |
| HDKEFF00, HDKMPE00 | 640×464, 640×432 | shared `c24d6ccb` | 196, 184 |
| HDKMAPA0/B0 | 640×1128/728 | shared `c24d6ccb` | 81, 98 |
| HDKCON00, HDKSYS00 | 640×160, 640×448 | shared `020f0497` | 114, 202 |
| HDKSKY00–04 | 640×480 / 640×320 | own each | 16 |
| HDKTITLE, HDKASK, HDKOPUS, HDKXSIV | small | own each | 16 |

## Repo layout
```
hdk-compat/
  README.md  LICENSE  .gitignore  HANDOFF.md
  pack/      -> what end users copy into their game folder
    Install.bat  Uninstall.bat  HDK-Patch.ps1
    ddraw.dll  ddraw.ini  LICENSE-cnc-ddraw.txt   (cnc-ddraw 7.1.0.0)
    alt/DDrawCompat/   (v0.7.2 fallback)
  tools/
    hdk_patch.py   (cross-platform EXE fix)
    xref.py        (analysis helper: disassemble around API/address refs)
```

## Open questions / decisions
- ~~Which wrapper to ship~~ → cnc-ddraw/GDI, confirmed by Behdad (step 39). DDrawCompat kept in `pack/alt/` only as a last resort (alt-tab freeze, 640×480 menus).
- Root cause of the black screen with cnc-ddraw's GPU renderers is not identified (both of the game's display paths affected). Could report upstream to cnc-ddraw with the game name and the results above.
- ~~Display mode registry value~~: not persisted at all (step 47); the game always starts fullscreen.
- Original long filename of `XSIVGA~1.AVI`.

## Next steps
**Status: v0.1 released, project parked (2026-11-30).** Items below are for when Behdad returns.
0. ~~Clean-install test~~: done (55–67). Only gap left: a real stock retail EXE (75 byte), which has only been tested on simulated copies.
1. ~~Confirm default + toggles~~ (done, steps 39–43). Save/load confirmed (step 45). Remaining: gamepad if available.
1b. Fullscreen menu-bar hit-testing: Behdad has his own idea for this (to be discussed). Stretching to 16:9 was **rejected** by Behdad.
2. ~~Auto-fullscreen installer step~~: not needed, the game always starts fullscreen (step 47).
3. ~~GitHub repo + release~~: done (steps 68–69). Repo: github.com/Behdad47/retro-pc-restorations, release `handkerchief-v0.1.0`.
4. Texture remaster (Behdad deciding): generate locally on the player's machine, never ship textures. Options: (1) deterministic pixel-art scaler (xBRZ/ScaleFX), reproducible and hash-verifiable, as the default; (2) opt-in local AI upscale (realesrgan-ncnn-vulkan, weights fetched from upstream), not bit-reproducible; (3) hand fixes only as recipes/settings, not pixel diffs. Needs the HD-rendering wrapper (option B) to actually show in game. See the "Texture remaster" section.
5. Nice-to-have: screenshots for the README; a pristine retail EXE to confirm the patch on a stock binary.
