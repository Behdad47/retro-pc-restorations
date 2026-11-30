@echo off
rem Handkerchief diagnostic: shipping config (Test 7 + Alt+Enter/F11 toggle fix)
cd /d "%~dp0.."
taskkill /im HDKWIN.EXE /f >nul 2>&1
timeout /t 1 /nobreak >nul
if exist ddraw.dll.off del ddraw.dll.off
copy /y "diag\cnc\ddraw.dll" ddraw.dll >nul
if exist DDrawCompat.ini del DDrawCompat.ini
copy /y "diag\ddraw.9-final.ini" ddraw.ini >nul
echo [%date% %time%] diag 9-final: shipping config (Test 7 + Alt+Enter/F11 toggle fix)>> hdk-compat.log
start "" HDKWIN.EXE
