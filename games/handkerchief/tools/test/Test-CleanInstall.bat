@echo off
rem Test the pack's Install.bat against a game folder given as the first argument.
rem Usage: Test-CleanInstall.bat "C:\path\to\game folder"   (a path with spaces is a good test)
if "%~1"=="" (echo Usage: %~nx0 "C:\path\to\game folder" & pause & exit /b 1)
call "%~dp0..\..\pack\Install.bat" "%~1"
