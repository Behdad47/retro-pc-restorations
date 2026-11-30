@echo off
rem Handkerchief black-screen diagnostic: cnc-ddraw, windowed, Direct3D9 renderer
cd /d "%~dp0.."
taskkill /im HDKWIN.EXE /f >nul 2>&1
timeout /t 1 /nobreak >nul
if exist ddraw.dll.off del ddraw.dll.off
copy /y "diag\cnc\ddraw.dll" ddraw.dll >nul
if exist DDrawCompat.ini del DDrawCompat.ini
copy /y "diag\ddraw.3-d3d9.ini" ddraw.ini >nul
echo [%date% %time%] diag 3-d3d9: cnc-ddraw, windowed, Direct3D9 renderer>> hdk-compat.log
start "" HDKWIN.EXE
