@echo off
rem Handkerchief diagnostic: DDrawCompat v0.7.2 (upscales the game's own fullscreen mode to desktop resolution)
cd /d "%~dp0.."
taskkill /im HDKWIN.EXE /f >nul 2>&1
timeout /t 1 /nobreak >nul
if exist ddraw.dll.off del ddraw.dll.off
copy /y "diag\ddrawcompat\ddraw.dll" ddraw.dll >nul
copy /y "diag\ddrawcompat\DDrawCompat.ini" DDrawCompat.ini >nul
echo [%date% %time%] diag 8-ddrawcompat: DDrawCompat v0.7.2 borderless desktop-res>> hdk-compat.log
start "" HDKWIN.EXE
