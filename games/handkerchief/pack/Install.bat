@echo off
rem Handkerchief Compatibility Pack - drop this pack's files into your HDKWIN folder and double-click.
rem Or run:  Install.bat "C:\path\to\HDKWIN"
setlocal
set "GAMEDIR=%~1"
if "%GAMEDIR%"=="" set "GAMEDIR=%~dp0"
rem strip trailing backslash, otherwise \" escapes the closing quote for PowerShell
if "%GAMEDIR:~-1%"=="\" set "GAMEDIR=%GAMEDIR:~0,-1%"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0HDK-Patch.ps1" -GameDir "%GAMEDIR%"
pause
