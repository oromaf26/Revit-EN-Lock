@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Stop_Revit_English.ps1"
exit /b %errorlevel%
