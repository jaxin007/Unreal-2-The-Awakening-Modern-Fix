# Changelog

## 1.1.0 - 2026-11-30

- **Alt+Tab fix (optional):** GOG's compatibility database also applies `IgnoreAltTab`, a keyboard hook that blocks Alt+Tab, Alt+Esc, Ctrl+Esc and the Windows key in game. The installer now asks whether to unregister it (one admin prompt; backup kept in `%ProgramData%\Unreal2-ModernFix`).
- New `tools\Enable-AltTab.cmd` to apply it later, or undo it with `-Restore`
- `install.ps1 -AltTab` / `-NoAltTab` to answer the question in advance
- `Uninstall.cmd` offers to restore GOG's original setting; `uninstall.ps1 -KeepAltTab` keeps Alt+Tab working

## 1.0.0 - 2026-11-30

First release.

- Includes dgVoodoo2 2.87.6 (`D3D8.dll` and default `dgVoodoo.conf`, unmodified and SHA-256 checked), so no internet connection is needed during installation
- Patches `unreal2.ini`: windowed at desktop resolution, precaching on, `ReduceMouseLag` off, 128 MB cache
- Launcher: starts the game without admin rights, undoes GOG's `SingleProcAffinity` CPU 0 pin, makes the window borderless, turns off mouse acceleration while playing, passes extra arguments (such as a map name) to the game
- "Unreal 2 The Awakening (Modern Fix)" shortcuts using GOG's high-resolution game icon
- Uninstaller restores the original files from `System\ModernFix-Backup`
