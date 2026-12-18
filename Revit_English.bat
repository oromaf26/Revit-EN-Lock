@echo off
setlocal
rem Start once, detached and without a console window. Keep this BAT alongside the PS1.
start "" powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0Revit-EN-Lock.ps1"
exit /b 0
