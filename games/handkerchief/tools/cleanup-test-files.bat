@echo off
rem Moves development/test leftovers out of the game folder into _to_delete\ (nothing is deleted).
rem Place in the HDKWIN folder and double-click. Delete _to_delete\ yourself afterwards.
cd /d "%~dp0"
if not exist HDKWIN.EXE (echo Run this from the HDKWIN folder. & pause & exit /b 1)
set "T=_to_delete"
if not exist "%T%" mkdir "%T%"
for %%D in (diag Shaders) do if exist "%%D\" move "%%D" "%T%\%%D" >nul && echo moved %%D\
for %%F in (DDrawCompat-HDKWIN.log DDrawCompat.ini ddraw.dll.off ddraw.ini.old) do if exist "%%F" move "%%F" "%T%\%%F" >nul && echo moved %%F
echo [%date% %time%] cleanup: test leftovers moved to %T%\>> hdk-compat.log
echo.
echo Done. Review and delete the %T% folder (and this .bat) when you're happy.
echo This window closes in 10 seconds.
timeout /t 10 >nul
