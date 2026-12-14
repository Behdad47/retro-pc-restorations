@echo off
rem Test the pack's Uninstall.bat against a game folder given as the first argument.
rem Usage: Test-CleanUninstall.bat "C:\path\to\game folder"   (a path with spaces is a good test)
if "%~1"=="" (echo Usage: %~nx0 "C:\path\to\game folder" & pause & exit /b 1)
call "%~dp0..\..\pack\Uninstall.bat" "%~1"
