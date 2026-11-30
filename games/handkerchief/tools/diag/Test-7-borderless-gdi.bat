@echo off
rem Handkerchief diagnostic: cnc-ddraw borderless upscaled, GDI renderer
cd /d "%~dp0.."
taskkill /im HDKWIN.EXE /f >nul 2>&1
timeout /t 1 /nobreak >nul
if exist ddraw.dll.off del ddraw.dll.off
copy /y "diag\cnc\ddraw.dll" ddraw.dll >nul
if exist DDrawCompat.ini del DDrawCompat.ini
copy /y "diag\ddraw.7-borderless-gdi.ini" ddraw.ini >nul
echo [%date% %time%] diag 7-borderless-gdi: cnc-ddraw borderless upscaled, GDI renderer>> hdk-compat.log
start "" HDKWIN.EXE
