@echo off
rem Handkerchief diagnostic: starts windowed; Alt+Enter = upscaled fullscreen at native res
cd /d "%~dp0.."
taskkill /im HDKWIN.EXE /f >nul 2>&1
timeout /t 1 /nobreak >nul
if exist ddraw.dll.off del ddraw.dll.off
copy /y "diag\cnc\ddraw.dll" ddraw.dll >nul
if exist DDrawCompat.ini del DDrawCompat.ini
copy /y "diag\ddraw.5-windowed-upscale.ini" ddraw.ini >nul
echo [%date% %time%] diag 5-windowed-upscale: starts windowed; Alt+Enter = upscaled fullscreen at native res>> hdk-compat.log
start "" HDKWIN.EXE
