# Unreal 2 Modern Fix - launcher
#
# Starts Unreal2.exe and, while the game runs:
#   1. Undoes the single-CPU pin applied by GOG's compatibility database ("SingleProcAffinity").
#      That pin squeezes the game, dgVoodoo2 and the graphics driver (70+ threads) onto CPU 0,
#      which also services most system interrupts - the cause of constant micro-stutter.
#   2. Keeps the game window borderless and exactly covering its monitor
#      (the game's own exclusive fullscreen only ever runs at 60 Hz).
#   3. Turns off Windows "Enhance pointer precision" (mouse acceleration) until the game exits.
#      The change is not saved to your profile, so it also reverts at next sign-in.
#
# It starts the game WITHOUT admin rights. GOG's shortcut forces admin, which the game does not need,
# and a normal-rights script is not allowed to adjust an elevated program's window.
# The script exits by itself when the game closes.

param(
  [switch]$KeepSingleCpu,            # leave GOG's single-CPU pin alone
  [switch]$KeepPointerAcceleration,  # do not touch Windows mouse acceleration
  [switch]$KeepBorder,               # do not make the window borderless
  # anything else is passed to Unreal2.exe, e.g. a map name:  Unreal2-ModernFix.ps1 M03A1
  [Parameter(ValueFromRemainingArguments = $true)][string[]]$GameArgs
)

$exe = Join-Path $PSScriptRoot "Unreal2.exe"
if (-not (Test-Path $exe)) { throw "Unreal2.exe not found next to this script ($PSScriptRoot)." }

Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class U2ModernFix {
  delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h, int i);
  [DllImport("user32.dll")] static extern int SetWindowLong(IntPtr h, int i, int v);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] static extern IntPtr MonitorFromWindow(IntPtr h, uint flags);
  [DllImport("user32.dll")] static extern bool GetMonitorInfo(IntPtr m, ref MONITORINFO mi);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] static extern bool SystemParametersInfo(uint action, uint param, int[] data, uint winIni);
  public struct RECT { public int L, T, R, B; }
  [StructLayout(LayoutKind.Sequential)] public struct MONITORINFO { public int cbSize; public RECT rcMonitor; public RECT rcWork; public int dwFlags; }

  // WS_CAPTION (BORDER|DLGFRAME) | WS_THICKFRAME | WS_SYSMENU | WS_MINIMIZEBOX | WS_MAXIMIZEBOX
  const int BorderBits = 0x00C00000 | 0x00040000 | 0x00080000 | 0x00020000 | 0x00010000;

  public static IntPtr FindViewport(int pid) {
    IntPtr found = IntPtr.Zero;
    EnumWindows((h, l) => {
      int p; GetWindowThreadProcessId(h, out p);
      if (p == pid && IsWindowVisible(h)) {
        var sb = new StringBuilder(256); GetClassName(h, sb, 256);
        if (sb.ToString().Contains("Viewport")) found = h;
      }
      return true;
    }, IntPtr.Zero);
    return found;
  }

  // Returns true if it had to change something.
  public static bool MakeBorderless(IntPtr h) {
    if (IsIconic(h)) return false;
    int style = GetWindowLong(h, -16);
    var mi = new MONITORINFO(); mi.cbSize = Marshal.SizeOf(typeof(MONITORINFO));
    if (!GetMonitorInfo(MonitorFromWindow(h, 2), ref mi)) return false;
    RECT r; GetWindowRect(h, out r);
    bool hasBorder = (style & BorderBits) != 0;
    bool coversMonitor = r.L == mi.rcMonitor.L && r.T == mi.rcMonitor.T && r.R == mi.rcMonitor.R && r.B == mi.rcMonitor.B;
    if (!hasBorder && coversMonitor) return false;
    if (hasBorder) SetWindowLong(h, -16, style & ~BorderBits);
    // SWP_FRAMECHANGED | SWP_NOZORDER | SWP_NOACTIVATE
    SetWindowPos(h, IntPtr.Zero, mi.rcMonitor.L, mi.rcMonitor.T, mi.rcMonitor.R - mi.rcMonitor.L, mi.rcMonitor.B - mi.rcMonitor.T, 0x0020 | 0x0004 | 0x0010);
    return true;
  }

  // SPI_GETMOUSE = 3, SPI_SETMOUSE = 4; data = { threshold1, threshold2, acceleration }.
  // winIni = 0: applies now, is NOT saved to the user profile.
  public static int[] GetMouse() { var m = new int[3]; SystemParametersInfo(3, 0, m, 0); return m; }
  public static void SetMouse(int[] m) { SystemParametersInfo(4, 0, m, 0); }
}
"@

# CPU mask: every logical CPU except physical core 0 (logical CPUs 0 and 1).
# Unreal2.exe is a 32-bit process, so its affinity mask can only cover the first 32 CPUs.
$cpuCount = [Math]::Min([Environment]::ProcessorCount, 32)
$allMask = ([int64]1 -shl $cpuCount) - 1
$wantMask = if ($cpuCount -gt 2) { $allMask -band (-bnot [int64]3) } else { $allMask }

# Run without elevation (overrides GOG's "run as administrator" flag for this launch only)
$env:__COMPAT_LAYER = "RunAsInvoker HighDpiAware"
if ($GameArgs) { $game = Start-Process -FilePath $exe -ArgumentList $GameArgs -WorkingDirectory $PSScriptRoot -PassThru }
else           { $game = Start-Process -FilePath $exe -WorkingDirectory $PSScriptRoot -PassThru }

$origMouse = [U2ModernFix]::GetMouse()
try {
  if (-not $KeepPointerAcceleration -and $origMouse[2] -ne 0) {
    [U2ModernFix]::SetMouse(@($origMouse[0], $origMouse[1], 0))
  }

  $affinityFixes = 0
  $borderFixTimes = New-Object System.Collections.Generic.List[datetime]
  $borderGiveUp = $KeepBorder.IsPresent

  while (-not $game.HasExited) {
    $h = [U2ModernFix]::FindViewport($game.Id)
    if ($h -ne [IntPtr]::Zero) {
      # The compatibility pin is applied during startup, so fix it once the game window exists
      # (and again if something re-applies it, at most 5 times).
      if (-not $KeepSingleCpu -and $affinityFixes -lt 5) {
        try {
          $game.Refresh()
          if ([int64]$game.ProcessorAffinity -ne $wantMask) {
            $game.ProcessorAffinity = [IntPtr]$wantMask
            $affinityFixes++
          }
        } catch { $affinityFixes = 5 }
      }
      # If the game keeps undoing the borderless window (a resize fight shows up as flicker), back off for good.
      if (-not $borderGiveUp -and [U2ModernFix]::MakeBorderless($h)) {
        $now = Get-Date
        $borderFixTimes.Add($now)
        if (@($borderFixTimes | Where-Object { ($now - $_).TotalSeconds -lt 10 }).Count -gt 4) { $borderGiveUp = $true }
      }
    }
    Start-Sleep -Milliseconds 500
  }
}
finally {
  [U2ModernFix]::SetMouse($origMouse)
}
