# Method

The workflow and rules every game in this repo follows.

## Rules
- **Never distribute game files** (EXE, art, audio, video, data). Players supply their own copy.
- **Remastered assets are derivative works.** Ship the pipeline that generates them from the player's own copy, or a recipe (settings), not the finished files.
- **Compatibility fixes only:** OS/version checks, rendering, input, paths, config, crashes. DRM, CD-key, trial and registration code are never touched, bypassed or analysed.
- **Never edit originals blindly:** verify, back up, log, and always provide an uninstall.

## Workflow per game
1. **Analyse first.** Folder tree; EXE headers and imports (DirectDraw, Direct3D, Glide, DirectPlay, DirectSound…); OS/version checks; where settings are *actually* stored (registry, INI or files: verify, don't assume); hardcoded paths; asset formats and palettes.
2. **Patcher.** Identify the EXE by byte signature, not whole-file hash (surviving copies are often already modified). For each change, accept "original" or "already fixed" bytes and abort on anything else. Plan all changes before writing any. Back up before the first write. Log the resulting hash. Ship `Install.bat`/`Uninstall.bat`, a PowerShell script, and a cross-platform Python equivalent.
3. **Test on real hardware with one-click launchers** (`Test-N.bat`) that swap configs/wrappers and relaunch, rather than hand-editing files.
4. **Compare wrappers early:** cnc-ddraw (try *every* renderer), DDrawCompat, dgVoodoo2. Judge alt-tab, window ↔ fullscreen toggling, menus/dialogs and scaling, not just "does it show a picture".
5. **Clean-install test** from a separate pack folder into an untouched copy in a folder with a different name and spaces, then uninstall.

## Checklist
Launches · picture · scaled fullscreen with correct aspect · toggle · alt-tab · audio · keyboard · gamepad · game speed · save/load · clean exit · install from separate folder · uninstall · network play (if any).

## Lessons so far
- *Handkerchief:* cnc-ddraw's `auto`/OpenGL/D3D9 renderers went black when upscaling and `gdi` worked; DDrawCompat froze on alt-tab. "DirectDraw Init Failed" was really missing bitmaps, caused by hardcoded `../Hdkwin/` paths. Display mode wasn't persisted anywhere, despite the menu option.
