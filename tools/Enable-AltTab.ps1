# Unreal 2 Modern Fix - re-enable Alt+Tab (optional, needs administrator rights once)
#
# GOG's installer registers a Windows compatibility database ("GOG.com Unreal 2 SE") that applies two
# fixes to Unreal2.exe and U2XMP.exe:
#   - IgnoreAltTab:       a low-level keyboard hook that swallows Alt+Tab, Alt+Esc, Ctrl+Esc and the Windows key
#   - SingleProcAffinity: pins the game to CPU 0 (the Modern Fix launcher already undoes this)
# Both were meant for the game's old exclusive fullscreen. With dgVoodoo2 and a borderless window they're no
# longer needed. This script backs up that database and unregisters it. Nothing else is changed.
#
# Usage:  Enable-AltTab.ps1            unregister GOG's database (backup kept in %ProgramData%\Unreal2-ModernFix)
#         Enable-AltTab.ps1 -Restore   register the backed-up database again (back to GOG's original behaviour)
#         -NoPause                     don't wait for Enter at the end (used by install.ps1 / uninstall.ps1)
# Exit codes: 0 = done or nothing to do, 1 = error, 2 = administrator permission was declined

param([switch]$Restore, [switch]$NoPause)

$ErrorActionPreference = 'Stop'
$Guid       = '{9f13ed99-8f89-4fa6-af22-8e8eb9bfad2f}'
$Desc       = 'GOG.com Unreal 2 SE'
$RegKey     = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\InstalledSDB\$Guid"
$BackupDir  = Join-Path $env:ProgramData 'Unreal2-ModernFix'
$BackupFile = Join-Path $BackupDir "GOG-Unreal2-SE-$Guid.sdb"
$SdbInst    = Join-Path $env:WINDIR 'System32\sdbinst.exe'

# Re-launch elevated (one UAC prompt)
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
  $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
  if ($Restore) { $argList += '-Restore' }
  if ($NoPause) { $argList += '-NoPause' }
  try { $p = Start-Process powershell.exe -Verb RunAs -ArgumentList $argList -Wait -PassThru }
  catch { Write-Host "Administrator permission was declined - nothing was changed." -ForegroundColor Yellow; exit 2 }
  exit $p.ExitCode
}

function Write-Step([string]$msg) { Write-Host "==> $msg" -ForegroundColor Cyan }

try {
  if ($Restore) {
    if (-not (Test-Path $BackupFile)) { throw "No backup found at $BackupFile - nothing to restore." }
    if (Test-Path $RegKey) { Write-Step "GOG's compatibility database is already registered - nothing to do." }
    else {
      & $SdbInst -q $BackupFile
      if (-not (Test-Path $RegKey)) { throw "sdbinst did not register the database (exit code $LASTEXITCODE)." }
      Write-Step "Registered GOG's compatibility database again. Alt+Tab is blocked in the game as before."
    }
  }
  else {
    if (-not (Test-Path $RegKey)) { Write-Step "GOG's compatibility database is not registered - Alt+Tab is not blocked by it. Nothing to do." }
    else {
      $info = Get-ItemProperty $RegKey
      if ($info.DatabaseDescription -ne $Desc) { throw "The registered database is '$($info.DatabaseDescription)', not '$Desc'. Not touching it." }
      $sdb = $info.DatabasePath
      if (-not (Test-Path $sdb)) { throw "Database file $sdb is missing." }
      New-Item -ItemType Directory -Force $BackupDir | Out-Null
      Copy-Item $sdb $BackupFile -Force
      Write-Step "Backed up $sdb to $BackupFile"
      & $SdbInst -q -u $sdb
      if (Test-Path $RegKey) { throw "sdbinst did not unregister the database (exit code $LASTEXITCODE)." }
      Write-Step "Unregistered '$Desc'. Alt+Tab and the Windows key now work in the game."
      Write-Host "To undo: run Enable-AltTab.cmd -Restore"
    }
  }
  $code = 0
}
catch { Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red; $code = 1 }

if (-not $NoPause) { Write-Host ""; Read-Host "Press Enter to close" | Out-Null }
exit $code
