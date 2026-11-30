@echo off
rem Handkerchief diagnostic: starts borderless fullscreen (upscaled); Alt+Enter = window
cd /d "%~dp0.."
taskkill /im HDKWIN.EXE /f >nul 2>&1
timeout /t 1 /nobreak >nul
if exist ddraw.dll.off del ddraw.dll.off
copy /y "diag\cnc\ddraw.dll" ddraw.dll >nul
if exist DDrawCompat.ini del DDrawCompat.ini
copy /y "diag\ddraw.6-borderless.ini" ddraw.ini >nul
echo [%date% %time%] diag 6-borderless: starts borderless fullscreen (upscaled); Alt+Enter = window>> hdk-compat.log
start "" HDKWIN.EXE
