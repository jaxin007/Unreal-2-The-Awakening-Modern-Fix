@echo off
rem Double-click to remove the Unreal 2 Modern Fix and restore your original files.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0uninstall.ps1" %*
echo.
pause
