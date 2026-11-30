@echo off
rem Handkerchief black-screen diagnostic: NO wrapper, native Windows DirectDraw
cd /d "%~dp0.."
taskkill /im HDKWIN.EXE /f >nul 2>&1
timeout /t 1 /nobreak >nul
if exist ddraw.dll.off del ddraw.dll.off
if exist ddraw.dll ren ddraw.dll ddraw.dll.off
if exist DDrawCompat.ini del DDrawCompat.ini
echo [%date% %time%] diag 4-native: NO wrapper, native Windows DirectDraw>> hdk-compat.log
start "" HDKWIN.EXE
