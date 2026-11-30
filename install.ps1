# Unreal 2 Modern Fix - installer
#
# What it does (all reversible with uninstall.ps1):
#   - backs up unreal2.ini (and any existing D3D8.dll / dgVoodoo.conf) to System\ModernFix-Backup
#   - installs dgVoodoo2's D3D8.dll (included unmodified in files\dgVoodoo2, SHA-256 checked)
#   - writes a dgVoodoo.conf (dgVoodoo2's default config with the settings this fix needs)
#   No internet connection is needed.
#   - patches a few keys in unreal2.ini (windowed at your desktop resolution, precaching, cache size)
#   - installs the launcher (Unreal2-ModernFix.ps1) and a "Unreal 2 The Awakening (Modern Fix)" shortcut
#   - optionally (asks first, needs admin once): re-enables Alt+Tab by unregistering GOG's compatibility
#     database for the game - see tools\Enable-AltTab.ps1
#
# Usage:  install.ps1 [-GamePath "<game folder or its System folder>"] [-NoShortcut] [-AltTab | -NoAltTab]

param(
  [string]$GamePath,
  [switch]$NoShortcut,
  [switch]$AltTab,     # apply the Alt+Tab fix without asking
  [switch]$NoAltTab    # skip the Alt+Tab fix without asking
)

$ErrorActionPreference = 'Stop'

$DgVoodooVersion = '2.87.6'
# Unmodified files from the official dgVoodoo2_87_6.zip (MS\x86\D3D8.dll and dgVoodoo.conf)
$DgVoodooDir     = Join-Path $PSScriptRoot 'files\dgVoodoo2'
$DgVoodooHashes  = @{
  'D3D8.dll'      = '25A0CEEB85FCC4675C6F964442EECC14FEDD504EFFD39C931A627249AD4685E2'
  'dgVoodoo.conf' = '45CC0EB8E6ED4F067ACA1B2E4AC1268DFBD164BBBD06D264C53E8A60642C4DBF'
}
$ShortcutName    = 'Unreal 2 The Awakening (Modern Fix).lnk'
$LauncherName    = 'Unreal2-ModernFix.ps1'
$BackupDirName   = 'ModernFix-Backup'

function Write-Step([string]$msg) { Write-Host "==> $msg" -ForegroundColor Cyan }

# ---------------------------------------------------------------- locate the game
function Resolve-SystemDir([string]$path) {
  if (-not $path) { return $null }
  foreach ($candidate in @($path, (Join-Path $path 'System'))) {
    if (Test-Path (Join-Path $candidate 'Unreal2.exe')) { return (Resolve-Path $candidate).Path }
  }
  return $null
}

function Find-Game {
  # GOG registry entries
  foreach ($root in 'HKLM:\SOFTWARE\WOW6432Node\GOG.com\Games', 'HKLM:\SOFTWARE\GOG.com\Games') {
    foreach ($key in @(Get-ChildItem $root -ErrorAction SilentlyContinue)) {
      $p = Get-ItemProperty $key.PSPath -ErrorAction SilentlyContinue
      if ($p -and $p.gameName -like 'Unreal 2*') {
        $s = Resolve-SystemDir $p.path; if ($s) { return $s }
      }
    }
  }
  # common install folders (GOG offline installer, GOG Galaxy, Steam)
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

function Select-GameFolder {
  try {
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = 'Select your Unreal 2 folder (the one that contains the "System" folder)'
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { return Resolve-SystemDir $dlg.SelectedPath }
  } catch { }
  return $null
}

$sys = if ($GamePath) { Resolve-SystemDir $GamePath } else { Find-Game }
if (-not $sys -and -not $GamePath) { $sys = Select-GameFolder }
if (-not $sys) { throw "Could not find Unreal2.exe. Run again with -GamePath ""<your Unreal 2 folder>""." }
Write-Step "Game found: $sys"

# Block only if this copy of the game is running (an unreadable path counts as "this copy" to be safe)
$running = @(Get-CimInstance Win32_Process -Filter "Name='Unreal2.exe'" | Where-Object { -not $_.ExecutablePath -or $_.ExecutablePath -like "$sys\*" })
if ($running.Count) { throw 'Unreal 2 is running. Close it and run the installer again.' }

# Write access check (GOG Galaxy installs under Program Files, which needs admin)
try { $probe = Join-Path $sys '.modernfix-write-test'; Set-Content $probe 'x'; Remove-Item $probe }
catch { throw "No write access to $sys. Right-click Install.cmd and choose 'Run as administrator'." }

# Check the included dgVoodoo2 files before touching anything in the game folder
foreach ($name in $DgVoodooHashes.Keys) {
  $p = Join-Path $DgVoodooDir $name
  if (-not (Test-Path $p)) { throw "Missing $p. Extract the whole zip (keep the 'files' folder next to install.ps1) and try again." }
  if ((Get-FileHash $p -Algorithm SHA256).Hash -ne $DgVoodooHashes[$name]) { throw "$p is damaged or not the original dgVoodoo2 $DgVoodooVersion file. Download the fix again." }
}

# ---------------------------------------------------------------- helpers
$ansi = [System.Text.Encoding]::Default

function Set-IniValue([string]$Text, [string]$Section, [string]$Key, [string]$Value) {
  # Sets Key=Value inside [Section] of an Unreal-style ini; adds the key or section if missing.
  $nl = "`r`n"
  $sec = [regex]::Match($Text, '(?ms)^\[' + [regex]::Escape($Section) + '\][^\r\n]*\r?\n(.*?)(?=^\[|\z)')
  if (-not $sec.Success) { return $Text.TrimEnd() + $nl + $nl + "[$Section]" + $nl + "$Key=$Value" + $nl }
  $body = $sec.Groups[1].Value
  $keyRx = '(?im)^' + [regex]::Escape($Key) + '=[^\r\n]*'
  if ([regex]::IsMatch($body, $keyRx)) { $body = [regex]::Replace($body, $keyRx, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) "$Key=$Value" }) }
  else { $body = "$Key=$Value" + $nl + $body }
  return $Text.Substring(0, $sec.Groups[1].Index) + $body + $Text.Substring($sec.Groups[1].Index + $sec.Groups[1].Length)
}

function Set-ConfValue([string]$Text, [string]$Section, [string]$Key, [string]$Value) {
  # dgVoodoo.conf uses "Key    = value"; keys like Resolution repeat across sections, so stay inside [Section].
  $sec = [regex]::Match($Text, '(?ms)^\[' + [regex]::Escape($Section) + '\][^\r\n]*\r?\n(.*?)(?=^\[|\z)')
  if (-not $sec.Success) { throw "dgVoodoo.conf has no [$Section] section - unexpected dgVoodoo version." }
  $body = $sec.Groups[1].Value
  $keyRx = '(?im)^(' + [regex]::Escape($Key) + '\s*)=[^\r\n]*'
  if (-not [regex]::IsMatch($body, $keyRx)) { throw "dgVoodoo.conf has no $Key in [$Section] - unexpected dgVoodoo version." }
  $body = [regex]::Replace($body, $keyRx, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $m.Groups[1].Value + '= ' + $Value })
  return $Text.Substring(0, $sec.Groups[1].Index) + $body + $Text.Substring($sec.Groups[1].Index + $sec.Groups[1].Length)
}

Add-Type @"
using System; using System.Runtime.InteropServices;
public static class U2Display {
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
  public struct DEVMODE { [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string dmDeviceName; public short dmSpecVersion, dmDriverVersion, dmSize, dmDriverExtra; public int dmFields; public int dmPositionX, dmPositionY; public int dmDisplayOrientation, dmDisplayFixedOutput; public short dmColor, dmDuplex, dmYResolution, dmTTOption, dmCollate; [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string dmFormName; public short dmLogPixels; public int dmBitsPerPel, dmPelsWidth, dmPelsHeight, dmDisplayFlags, dmDisplayFrequency, dmICMMethod, dmICMIntent, dmMediaType, dmDitherType, dmReserved1, dmReserved2, dmPanningWidth, dmPanningHeight; }
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern bool EnumDisplaySettings(string dev, int mode, ref DEVMODE dm);
  // Physical resolution of the primary display (not affected by Windows display scaling)
  public static int[] Primary() { var dm = new DEVMODE(); dm.dmSize = (short)Marshal.SizeOf(dm); EnumDisplaySettings(null, -1, ref dm); return new int[] { dm.dmPelsWidth, dm.dmPelsHeight, dm.dmDisplayFrequency }; }
}
"@

# ---------------------------------------------------------------- backup (first install only)
$backup = Join-Path $sys $BackupDirName
$stateFile = Join-Path $backup 'install-state.txt'
if (-not (Test-Path $stateFile)) {
  Write-Step "Backing up original files to $backup"
  New-Item -ItemType Directory -Force $backup | Out-Null
  $state = @()
  foreach ($f in 'unreal2.ini', 'D3D8.dll', 'dgVoodoo.conf') {
    $src = Join-Path $sys $f
    if (Test-Path $src) { Copy-Item $src (Join-Path $backup $f) -Force; $state += "existed:$f" } else { $state += "added:$f" }
  }
  Set-Content -Path $stateFile -Value $state -Encoding ASCII
} else {
  Write-Step "Backup already exists (re-install) - keeping the original backup"
}

# ---------------------------------------------------------------- dgVoodoo2
Write-Step "Installing dgVoodoo2 $DgVoodooVersion"
Copy-Item (Join-Path $DgVoodooDir 'D3D8.dll') (Join-Path $sys 'D3D8.dll') -Force

$conf = [IO.File]::ReadAllText((Join-Path $DgVoodooDir 'dgVoodoo.conf'), $ansi)
$conf = Set-ConfValue $conf 'General'    'FullScreenMode'          'false'          # keep the game windowed (launcher makes it borderless)
$conf = Set-ConfValue $conf 'GeneralExt' 'PresentationModel'       'flip_discard'   # modern flip presentation
$conf = Set-ConfValue $conf 'DirectX'    'AppControlledScreenMode' 'false'          # ignore the game's broken fullscreen switch
$conf = Set-ConfValue $conf 'DirectX'    'ForceVerticalSync'       'true'           # even frame pacing at your refresh rate
$conf = Set-ConfValue $conf 'DirectX'    'VRAM'                    '1024'           # sane VRAM size for a 2003 engine
$conf = Set-ConfValue $conf 'DirectX'    'dgVoodooWatermark'       'false'
[IO.File]::WriteAllText((Join-Path $sys 'dgVoodoo.conf'), $conf, $ansi)
Write-Step "Installed dgVoodoo2 D3D8.dll and dgVoodoo.conf"

# ---------------------------------------------------------------- unreal2.ini
$ini = Join-Path $sys 'unreal2.ini'
if (-not (Test-Path $ini)) {
  # The game creates unreal2.ini from Default.ini on first launch; do the same so we can patch it.
  $def = Join-Path $sys 'Default.ini'
  if (-not (Test-Path $def)) { throw "Neither unreal2.ini nor Default.ini found in $sys." }
  Copy-Item $def $ini
}
$res = [U2Display]::Primary()
$w = $res[0]; $h = $res[1]
Write-Step "Patching unreal2.ini (resolution ${w}x${h})"
$t = [IO.File]::ReadAllText($ini, $ansi)
$t = Set-IniValue $t 'WinDrv.WindowsClient'    'StartupFullscreen'   'False'
$t = Set-IniValue $t 'WinDrv.WindowsClient'    'WindowedViewportX'   "$w"
$t = Set-IniValue $t 'WinDrv.WindowsClient'    'WindowedViewportY'   "$h"
$t = Set-IniValue $t 'WinDrv.WindowsClient'    'FullscreenViewportX' "$w"
$t = Set-IniValue $t 'WinDrv.WindowsClient'    'FullscreenViewportY' "$h"
$t = Set-IniValue $t 'D3DDrv.D3DRenderDevice'  'UsePrecaching'       'True'
$t = Set-IniValue $t 'D3DDrv.D3DRenderDevice'  'ReduceMouseLag'      'False'
$t = Set-IniValue $t 'Engine.GameEngine'       'CacheSizeMegs'       '128'
[IO.File]::WriteAllText($ini, $t, $ansi)

# ---------------------------------------------------------------- launcher + shortcuts
Copy-Item (Join-Path $PSScriptRoot "files\$LauncherName") (Join-Path $sys $LauncherName) -Force
Write-Step "Installed launcher $LauncherName"

# Shortcut icon: the high-resolution icon GOG ships in the game folder, else the exe's own small icon
$gogIcon = Join-Path (Split-Path $sys) 'gfw_high.ico'
$iconLocation = if (Test-Path $gogIcon) { "$gogIcon,0" } else { "$(Join-Path $sys 'Unreal2.exe'),0" }

if (-not $NoShortcut) {
  $sh = New-Object -ComObject WScript.Shell
  foreach ($dir in [Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('Programs')) {
    $lnk = $sh.CreateShortcut((Join-Path $dir $ShortcutName))
    $lnk.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    $lnk.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$(Join-Path $sys $LauncherName)`""
    $lnk.WorkingDirectory = $sys
    $lnk.IconLocation = $iconLocation
    $lnk.WindowStyle = 7
    $lnk.Description = 'Unreal 2 with the Modern Fix (dgVoodoo2, borderless, stutter fix)'
    $lnk.Save()
  }
  Write-Step "Created '$($ShortcutName -replace '\.lnk$','')' shortcuts on the Desktop and in the Start menu"
}

# ---------------------------------------------------------------- optional: Alt+Tab
$gogSdbKey    = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\InstalledSDB\{9f13ed99-8f89-4fa6-af22-8e8eb9bfad2f}'
$altTabScript = Join-Path $PSScriptRoot 'tools\Enable-AltTab.ps1'
if ((Test-Path $gogSdbKey) -and (Test-Path $altTabScript) -and -not $NoAltTab) {
  Write-Host ""
  Write-Host "GOG's compatibility settings for this game block Alt+Tab and the Windows key while you play."
  Write-Host "The fix can turn that off. Windows asks for administrator permission once; Uninstall.cmd undoes it."
  $doIt = $AltTab.IsPresent
  if (-not $doIt) { $answer = Read-Host "Also re-enable Alt+Tab? [Y/n]"; $doIt = ($answer -eq '' -or $answer -match '^\s*(y|yes)\s*$') }
  if ($doIt) {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $altTabScript -NoPause | Out-Host
    if (Test-Path $gogSdbKey) { Write-Host "Alt+Tab fix was not applied. You can run tools\Enable-AltTab.cmd later." -ForegroundColor Yellow }
    else { Write-Step "Alt+Tab re-enabled (GOG's compatibility database unregistered, backup in $env:ProgramData\Unreal2-ModernFix)" }
  }
  else { Write-Step "Alt+Tab fix skipped. You can run tools\Enable-AltTab.cmd later." }
}

Write-Host ""
Write-Host "Done. Start the game with the '$($ShortcutName -replace '\.lnk$','')' shortcut." -ForegroundColor Green
Write-Host "Do not enable Fullscreen in the game's options - the window is already borderless at ${w}x${h}."
