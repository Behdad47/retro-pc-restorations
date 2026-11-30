@echo off
rem Restores the original HDKWIN.EXE from HDKWIN.EXE.bak and removes the DirectDraw wrapper.
setlocal
set "GAMEDIR=%~1"
if "%GAMEDIR%"=="" set "GAMEDIR=%~dp0"
rem strip trailing backslash, otherwise \" escapes the closing quote for PowerShell
if "%GAMEDIR:~-1%"=="\" set "GAMEDIR=%GAMEDIR:~0,-1%"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0HDK-Patch.ps1" -GameDir "%GAMEDIR%" -Uninstall
pause
