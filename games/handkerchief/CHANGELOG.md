# Changelog: Handkerchief Compatibility Pack

## v0.1.0 (2026-11-30)
First release.
- Skips the "This game will not run on Windows NT" refusal on Windows 10/11.
- Fixes "DirectDraw Init Failed" when the game folder isn't named `HDKWIN` (20 hardcoded asset paths made relative to the game folder).
- Sharp borderless fullscreen at native resolution with 4:3 kept (cnc-ddraw 7.1.0.0, GDI renderer). Alt+Enter / F11 toggle window ↔ fullscreen; alt-tab works.
- DDrawCompat v0.7.2 included as a fallback wrapper.
- Signature-checked, reversible patcher (PowerShell + Python) with automatic backup, logging and one-click install/uninstall.
- Known issue: the game's menu bar needs Alt+click in fullscreen.
