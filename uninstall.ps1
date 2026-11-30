# Unreal 2 Modern Fix - uninstaller
# Restores the files backed up by install.ps1 and removes everything the fix added.
#
# If the optional Alt+Tab fix was applied, it also offers to register GOG's compatibility database again.
#
# Usage:  uninstall.ps1 [-GamePath "<game folder or its System folder>"] [-KeepAltTab]

param(
  [string]$GamePath,
  [switch]$KeepAltTab   # leave Alt+Tab working (don't restore GOG's compatibility database)
)

$ErrorActionPreference = 'Stop'
$ShortcutName  = 'Unreal 2 The Awakening (Modern Fix).lnk'
$LauncherName  = 'Unreal2-ModernFix.ps1'
$BackupDirName = 'ModernFix-Backup'

function Write-Step([string]$msg) { Write-Host "==> $msg" -ForegroundColor Cyan }

function Resolve-SystemDir([string]$path) {
  if (-not $path) { return $null }
  foreach ($candidate in @($path, (Join-Path $path 'System'))) {
    if (Test-Path (Join-Path $candidate $BackupDirName)) { return (Resolve-Path $candidate).Path }
  }
  return $null
}

function Find-Installed {
  # Use the shortcut the installer created, then fall back to common folders.
  $sh = New-Object -ComObject WScript.Shell
  foreach ($dir in [Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('Programs')) {
    $p = Join-Path $dir $ShortcutName
    if (Test-Path $p) { $s = Resolve-SystemDir $sh.CreateShortcut($p).WorkingDirectory; if ($s) { return $s } }
  }
  $roots = @('C:\GOG Games', "${env:ProgramFiles(x86)}\GOG Galaxy\Games", "${env:ProgramFiles(x86)}\GOG.com",
             "${env:ProgramFiles(x86)}\Steam\steamapps\common", 'D:\GOG Games', 'D:\SteamLibrary\steamapps\common')
  foreach ($r in $roots) {
    if (-not (Test-Path $r)) { continue }
    foreach ($dir in Get-ChildItem $r -Directory -Filter 'Unreal*2*' -ErrorAction SilentlyContinue) {
      $s = Resolve-SystemDir $dir.FullName; if ($s) { return $s }
    }
  }
  return $null
}

$sys = if ($GamePath) { Resolve-SystemDir $GamePath } else { Find-Installed }
if (-not $sys) { throw "Could not find an Unreal 2 folder with the Modern Fix installed. Run again with -GamePath ""<your Unreal 2 folder>""." }
Write-Step "Game found: $sys"

# Block only if this copy of the game is running (an unreadable path counts as "this copy" to be safe)
$running = @(Get-CimInstance Win32_Process -Filter "Name='Unreal2.exe'" | Where-Object { -not $_.ExecutablePath -or $_.ExecutablePath -like "$sys\*" })
if ($running.Count) { throw 'Unreal 2 is running. Close it and run the uninstaller again.' }

$backup = Join-Path $sys $BackupDirName
$state = Get-Content (Join-Path $backup 'install-state.txt')
foreach ($line in $state) {
  $kind, $name = $line -split ':', 2
  $target = Join-Path $sys $name
  if ($kind -eq 'existed') { Copy-Item (Join-Path $backup $name) $target -Force; Write-Step "Restored $name" }
  elseif ($kind -eq 'added' -and (Test-Path $target)) { Remove-Item $target -Force; Write-Step "Removed $name" }
}

$launcher = Join-Path $sys $LauncherName
if (Test-Path $launcher) { Remove-Item $launcher -Force; Write-Step "Removed $LauncherName" }

foreach ($dir in [Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('Programs')) {
  $p = Join-Path $dir $ShortcutName
  if (Test-Path $p) { Remove-Item $p -Force }
}
Write-Step "Removed shortcuts"

Remove-Item $backup -Recurse -Force

# Optional Alt+Tab fix: put GOG's compatibility database back
$gogSdbKey    = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\InstalledSDB\{9f13ed99-8f89-4fa6-af22-8e8eb9bfad2f}'
$sdbBackup    = Join-Path $env:ProgramData 'Unreal2-ModernFix\GOG-Unreal2-SE-{9f13ed99-8f89-4fa6-af22-8e8eb9bfad2f}.sdb'
$altTabScript = Join-Path $PSScriptRoot 'tools\Enable-AltTab.ps1'
if ((Test-Path $sdbBackup) -and -not (Test-Path $gogSdbKey) -and (Test-Path $altTabScript) -and -not $KeepAltTab) {
  Write-Host ""
  Write-Host "The Alt+Tab fix is active (GOG's compatibility database for the game is unregistered)."
  $answer = Read-Host "Restore GOG's original setting? Alt+Tab will be blocked in the game again. [Y/n]"
  if ($answer -eq '' -or $answer -match '^\s*(y|yes)\s*$') {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $altTabScript -Restore -NoPause | Out-Host
    if (Test-Path $gogSdbKey) { Write-Step "Restored GOG's compatibility database" }
    else { Write-Host "GOG's compatibility database was not restored. You can run tools\Enable-AltTab.cmd -Restore later." -ForegroundColor Yellow }
  }
  else { Write-Step "Kept Alt+Tab working" }
}

Write-Host ""
Write-Host "Unreal 2 Modern Fix removed. Your original settings are back." -ForegroundColor Green
