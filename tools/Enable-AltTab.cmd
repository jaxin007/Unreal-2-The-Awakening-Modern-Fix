@echo off
rem Double-click to let Alt+Tab work in Unreal 2 (asks for administrator rights once).
rem Run "Enable-AltTab.cmd -Restore" to undo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Enable-AltTab.ps1" %*
