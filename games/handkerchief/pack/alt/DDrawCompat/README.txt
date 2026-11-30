Alternative wrapper: DDrawCompat v0.7.2 (github.com/narzoul/DDrawCompat, 0BSD).
Tested with Handkerchief on 2026-11-01: fullscreen 1920x1080 works, BUT alt-tab freezes
the game and in-game menus/dialogs stay at 640x480. Use only if the default setup fails.
Use it if the default cnc-ddraw setup gives you a black screen:
  1. In the game folder, replace ddraw.dll with the ddraw.dll from this folder.
  2. Copy DDrawCompat.ini next to it (ddraw.ini can stay, it is ignored).
  3. In the game, make sure Option > Toggle Display Mode is set to fullscreen.
To go back, run Install.bat again.
