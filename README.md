<p align="center">
  <img src="assets/banner.jpg" alt="Unreal II: The Awakening - Modern Fix" width="100%">
</p>

<p align="center">
  <b>Makes the GOG release of <i>Unreal II: The Awakening</i> run properly on a modern Windows PC.</b><br>
  No fullscreen crashes &nbsp;·&nbsp; borderless at your monitor's full refresh rate &nbsp;·&nbsp; no micro-stutter
</p>

<p align="center">
  <a href="https://github.com/jaxin007/Unreal-2-The-Awakening-Modern-Fix/releases/latest/download/Unreal2-Modern-Fix.zip"><img src="https://img.shields.io/badge/Download-Unreal2--Modern--Fix.zip-ffb24a?style=for-the-badge&logo=github&logoColor=white" alt="Download"></a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Windows-10%20%7C%2011-0078D6?logo=windows&logoColor=white" alt="Windows 10 | 11">
  <img src="https://img.shields.io/badge/GOG-Unreal%20II%20Special%20Edition-86328A?logo=gogdotcom&logoColor=white" alt="GOG Unreal II Special Edition">
  <img src="https://img.shields.io/badge/dgVoodoo2-2.87.6-e8590c" alt="dgVoodoo2 2.87.6">
  <img src="https://img.shields.io/github/v/release/jaxin007/Unreal-2-The-Awakening-Modern-Fix?color=2ea043" alt="Release">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT License">
</p>

<p align="center">
  <a href="#install-guide">Install guide</a> &nbsp;•&nbsp;
  <a href="#what-it-fixes">What it fixes</a> &nbsp;•&nbsp;
  <a href="#screenshots">Screenshots</a> &nbsp;•&nbsp;
  <a href="#how-it-works">How it works</a> &nbsp;•&nbsp;
  <a href="#troubleshooting">Troubleshooting</a> &nbsp;•&nbsp;
  <a href="#faq">FAQ</a>
</p>

---

## What it fixes

| | Symptom | Cause | Fix |
|:-:|---|---|---|
| 💥 | **Crash when you turn on fullscreen**<br><sub>`Error setting display mode: CreateDevice failed (D3DERR_NOTAVAILABLE)` or `General protection fault! History: PrecachingVertexBuffers <- Precaching <- ...`</sub> | The game's Direct3D 8 renderer can't create a fullscreen device on current GPU drivers | [dgVoodoo2](https://github.com/dege-diosg/dgVoodoo2) translates the game's Direct3D 8 to Direct3D 11 |
| 🐢 | **Fullscreen is stuck at 60 Hz**, even on a 144 / 240 / 360 Hz monitor | The game's exclusive fullscreen always ends up at 60 Hz, whatever `DesiredRefreshRate` says | The game runs in a **borderless window that covers the screen**, so it uses your desktop's refresh rate |
| 〰️ | **Constant micro-stutter**, even when turning with the keyboard and at a locked frame rate | GOG's installer registers a Windows compatibility database (*"GOG.com Unreal 2 SE"*) that applies **`SingleProcAffinity`**. The game, dgVoodoo2 and the GPU driver (70+ threads) all end up on **CPU 0**, which also handles most system interrupts | The launcher lets the game use **every CPU except core 0** once it has started |
| 🖱️ | **Mouse-look speed feels inconsistent** | In a window the game steers by the Windows cursor, so Windows mouse acceleration applies | "Enhance pointer precision" is turned off while you play and restored when you quit |
| ⌨️ | **Alt+Tab and the Windows key do nothing in game** | The same GOG compatibility database also applies **`IgnoreAltTab`**, a low-level keyboard hook that swallows Alt+Tab, Alt+Esc, Ctrl+Esc and the Windows key | *Optional:* the installer offers to unregister GOG's database (one admin prompt). A backup is kept, and the uninstaller can restore it |

---

## Install guide

> **You need:** the **GOG** version of *Unreal II: The Awakening Special Edition* and Windows 10 or 11. Everything else is in the download, so no internet connection is needed during installation.

### 1. Download

Download **[Unreal2-Modern-Fix.zip](https://github.com/jaxin007/Unreal-2-The-Awakening-Modern-Fix/releases/latest/download/Unreal2-Modern-Fix.zip)** from the [latest release](https://github.com/jaxin007/Unreal-2-The-Awakening-Modern-Fix/releases/latest).

### 2. Extract

Right-click the zip → **Extract All…** → pick any folder, such as your Downloads folder. Don't run anything from inside the zip.

### 3. Run the installer

1. **Close the game** if it's running.
2. Double-click **`Install.cmd`**.
   - If Windows shows *"Windows protected your PC"*, click **More info → Run anyway**. If it shows *"The publisher could not be verified"*, click **Run**. The scripts are plain text, so you can read them first.
   - The installer finds the game by itself. If it can't, it asks you to pick the game folder: the one that contains `System`.
   - Is the game in `C:\Program Files (x86)\GOG Galaxy\Games\...`? Then right-click `Install.cmd` → **Run as administrator**.
3. At the end it asks **`Also re-enable Alt+Tab? [Y/n]`**. Press **Enter** (yes) and approve the Windows admin prompt, or type **n** to keep GOG's Alt+Tab block. See [Alt+Tab](#alttab) below.
4. When it finishes, you'll see something like this:

```text
==> Game found: C:\GOG Games\Unreal 2 – The Awakening Special Edition\System
==> Backing up original files to C:\GOG Games\Unreal 2 – The Awakening Special Edition\System\ModernFix-Backup
==> Installing dgVoodoo2 2.87.6
==> Installed dgVoodoo2 D3D8.dll and dgVoodoo.conf
==> Patching unreal2.ini (resolution 2560x1440)
==> Installed launcher Unreal2-ModernFix.ps1
==> Created 'Unreal 2 The Awakening (Modern Fix)' shortcuts on the Desktop and in the Start menu

GOG's compatibility settings for this game block Alt+Tab and the Windows key while you play.
The fix can turn that off. Windows asks for administrator permission once; Uninstall.cmd undoes it.
Also re-enable Alt+Tab? [Y/n]:
==> Alt+Tab re-enabled (GOG's compatibility database unregistered, backup in C:\ProgramData\Unreal2-ModernFix)

Done. Start the game with the 'Unreal 2 The Awakening (Modern Fix)' shortcut.
Do not enable Fullscreen in the game's options - the window is already borderless at 2560x1440.
```

### 4. Play

Start the game with the new <img src="assets/icons/unreal2-64.png" width="20" align="top" alt=""> **Unreal 2 The Awakening (Modern Fix)** shortcut on your desktop or in the Start menu.

<p align="center">
  <img src="assets/screenshots/main-menu.jpg" width="85%" alt="Main menu, borderless at 2560x1440">
  <br><sub>The main menu should fill the whole screen with no window border.</sub>
</p>

> [!IMPORTANT]
> - **Always use the "Modern Fix" shortcut.** GOG's own shortcut skips the launcher, so you get the window border and the CPU 0 stutter back.
> - **Don't turn on *Fullscreen* in the game's options.** The window already covers the screen, and the game's own fullscreen is the part that's stuck at 60 Hz.

### Uninstall

Close the game and double-click **`Uninstall.cmd`**. It puts back your original `unreal2.ini` (and any `D3D8.dll` / `dgVoodoo.conf` you had before) from `System\ModernFix-Backup`, then removes the launcher and the shortcuts. If you applied the Alt+Tab fix, it asks whether to restore GOG's original setting (Enter = yes).

<details>
<summary><b>Advanced: install from PowerShell or to a specific folder</b></summary>

```powershell
# from the extracted folder
powershell -ExecutionPolicy Bypass -File .\install.ps1 -GamePath "D:\Games\Unreal 2 - The Awakening Special Edition"
powershell -ExecutionPolicy Bypass -File .\install.ps1 -NoShortcut      # don't create shortcuts
powershell -ExecutionPolicy Bypass -File .\install.ps1 -AltTab          # apply the Alt+Tab fix without asking
powershell -ExecutionPolicy Bypass -File .\install.ps1 -NoAltTab        # skip the Alt+Tab fix without asking
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1 -GamePath "D:\Games\Unreal 2 - The Awakening Special Edition"
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1 -KeepAltTab    # uninstall but keep Alt+Tab working
```
</details>

### Alt+Tab

GOG's compatibility database for the game (*"GOG.com Unreal 2 SE"*) applies **`IgnoreAltTab`**. That's a Windows compatibility fix that installs a low-level keyboard hook swallowing **Alt+Tab, Alt+Esc, Ctrl+Esc and the Windows key** while the game runs. It made sense for the game's old exclusive fullscreen, where alt-tabbing could blank or crash the game. With dgVoodoo2 and a borderless window, switching away is safe.

The launcher can't remove a hook from inside another program, so the fix **unregisters GOG's database** for this game with Windows' own `sdbinst` tool. That's the only change the Modern Fix makes outside the game folder, so it needs administrator rights once and it's optional:

- **During install:** answer **Y** (or just press Enter) at the prompt.
- **Any time later:** double-click **`tools\Enable-AltTab.cmd`**.
- **Undo:** run **`tools\Enable-AltTab.cmd -Restore`**, or answer **Y** when `Uninstall.cmd` asks.

The script refuses to touch anything except the database named *"GOG.com Unreal 2 SE"*. It keeps a backup in `C:\ProgramData\Unreal2-ModernFix` before unregistering it. The database also contains GOG's CPU 0 pin, which goes away at the same time; the launcher was already undoing that anyway.

Until you apply it, **Ctrl+Shift+Esc** and **Ctrl+Alt+Del** still work while the game is running.

---

## Screenshots

<sub>All taken with this fix at 2560×1440, 360 Hz.</sub>

<table>
  <tr>
    <td width="50%"><img src="assets/screenshots/avalon.jpg" alt="Avalon"></td>
    <td width="50%"><img src="assets/screenshots/atlantis.jpg" alt="TCA Atlantis"></td>
  </tr>
  <tr>
    <td align="center"><sub><b>Avalon</b></sub></td>
    <td align="center"><sub><b>TCA Atlantis</b></sub></td>
  </tr>
  <tr>
    <td width="50%"><img src="assets/screenshots/m01-bridge.jpg" alt="Mission 1"></td>
    <td width="50%"><img src="assets/screenshots/m01-snow.jpg" alt="Mission 1"></td>
  </tr>
  <tr>
    <td align="center"><sub><b>Mission 1</b></sub></td>
    <td align="center"><sub><b>Mission 1</b></sub></td>
  </tr>
  <tr>
    <td colspan="2"><img src="assets/screenshots/acheron.jpg" alt="Acheron cutscene"></td>
  </tr>
  <tr>
    <td colspan="2" align="center"><sub><b>Acheron</b> (in-engine cutscene)</sub></td>
  </tr>
</table>

---

## How it works

```mermaid
flowchart LR
    S["Modern Fix shortcut"] --> L["Launcher<br/>Unreal2-ModernFix.ps1"]
    L -- "starts without admin rights" --> G["Unreal2.exe"]
    G -- "Direct3D 8" --> D["dgVoodoo2<br/>D3D8.dll"]
    D -- "Direct3D 11" --> V["GPU driver"]
    L -. "CPU affinity: CPU 0 only → all CPUs except core 0" .-> G
    L -. "borderless window, exactly covering the monitor" .-> G
    L -. "mouse acceleration off until the game exits" .-> G
```

### What gets changed

Everything is inside the game's `System` folder, plus the two shortcuts. All of it is undone by `Uninstall.cmd`.

| File | Change |
|---|---|
| `D3D8.dll` | dgVoodoo2 2.87.6 (x86), included unmodified from its [official release](https://github.com/dege-diosg/dgVoodoo2/releases/tag/2.87.6) and SHA-256 checked before installing |
| `dgVoodoo.conf` | dgVoodoo2's default config with `FullScreenMode = false`, `PresentationModel = flip_discard`, `AppControlledScreenMode = false`, `ForceVerticalSync = true` (DirectX), `VRAM = 1024`, `dgVoodooWatermark = false` |
| `unreal2.ini` | `StartupFullscreen=False`, window and fullscreen size = your desktop resolution, `UsePrecaching=True`, `ReduceMouseLag=False`, `CacheSizeMegs=128` |
| `Unreal2-ModernFix.ps1` | The launcher |
| `ModernFix-Backup\` | Your original files, for the uninstaller |

The shortcuts use the high-resolution `gfw_high.ico` that GOG already puts in the game folder.

**Outside the game folder,** and only if you accept the [Alt+Tab fix](#alttab): GOG's compatibility database *"GOG.com Unreal 2 SE"* is unregistered. A backup is kept in `C:\ProgramData\Unreal2-ModernFix`.

### The launcher

`Unreal2-ModernFix.ps1` starts the game and stays in the background until you quit. While the game runs, it:

1. **starts the game without admin rights.** GOG sets `Unreal2.exe` to always run as administrator, which the game doesn't need. A normal-rights script also isn't allowed to adjust an elevated program's window, so the launcher needs this.
2. **widens the CPU affinity** from CPU 0 only (`0x1`) to every logical CPU except core 0, once the game window exists.
3. **removes the window border** and sizes the window to cover its monitor exactly. If the game keeps fighting the resize, the launcher backs off rather than cause flicker.
4. **turns off mouse acceleration** and restores it on exit. The change is never saved to your profile.

You can change its behaviour by editing the shortcut (right-click → *Properties* → *Target*) and adding switches after the script path:

| Switch | Effect |
|---|---|
| `-KeepSingleCpu` | leave GOG's single-CPU pin alone |
| `-KeepBorder` | don't make the window borderless |
| `-KeepPointerAcceleration` | don't touch Windows mouse acceleration |
| `<MapName>` | anything else is passed to the game, e.g. `M10_Avalon` loads that map directly |

### How the stutter was tracked down

The stutter survived every usual fix, so each possible cause was ruled out with an A/B test:

| Suspect | Test | Result |
|---|---|---|
| Mouse polling / input | Turn the camera with the keyboard instead | ❌ still stutters |
| Audio (OpenAL) | Sound off completely | ❌ still stutters |
| Uncapped frame rate | Lock to 120 fps | ⚠️ better, still stutters |
| Borderless / DWM presentation | Real exclusive fullscreen, perfectly paced | ⚠️ slightly better, still stutters |
| **CPU affinity** | Let the game use all CPUs except core 0 | ✅ **smooth** |

The cause turned out to be the affinity mask `0x1` on the running game. GOG's compatibility database
`C:\Windows\AppPatch\CustomSDB\{9f13ed99-8f89-4fa6-af22-8e8eb9bfad2f}.sdb` applies `SingleProcAffinity` (and `IgnoreAltTab`)
to `Unreal2.exe` and `U2XMP.exe`. That was probably a sensible workaround in 2013 for the engine's dual-core timer bugs. On today's CPUs it forces the whole game onto the busiest core.

**See it yourself:** start the game from GOG's shortcut, open Task Manager → *Details* → right-click `Unreal2.exe` → *Set affinity*. Only CPU 0 is ticked.

---

## Troubleshooting

<details>
<summary><b>"Running scripts is disabled on this system" / SmartScreen warning</b></summary>

`Install.cmd`, `Uninstall.cmd` and the shortcut start PowerShell with `-ExecutionPolicy Bypass` for these scripts only. Your system policy isn't changed. SmartScreen warns about any downloaded script: click **More info → Run anyway**.
</details>

<details>
<summary><b>The window still has a border / the stutter is back</b></summary>

You started the game from GOG's shortcut or GOG Galaxy. Use the **Unreal 2 The Awakening (Modern Fix)** shortcut instead.
</details>

<details>
<summary><b>The picture flickers</b></summary>

Something is fighting the launcher over the window size. Make sure `StartupFullscreen=False` in `System\unreal2.ini`, and don't turn on Fullscreen in the game's options.
</details>

<details>
<summary><b><code>General protection fault ... PrecachingVertexBuffers</code> is back</b></summary>

Set `UsePrecaching=False` under `[D3DDrv.D3DRenderDevice]` in `System\unreal2.ini`. You may see small hitches the first time new areas load.
</details>

<details>
<summary><b>The installer can't find my game</b></summary>

Pick the folder in the dialog that appears, or run `install.ps1 -GamePath "<your Unreal 2 folder>"`. The folder you pick should contain `System\Unreal2.exe`.
</details>

<details>
<summary><b>"No write access" during install</b></summary>

The game is installed under `Program Files`. Right-click `Install.cmd` → **Run as administrator**.
</details>

<details>
<summary><b>Alt+Tab / the Windows key still doesn't work</b></summary>

The Alt+Tab fix wasn't applied, or the admin prompt was declined. Double-click `tools\Enable-AltTab.cmd`. If GOG Galaxy repairs or reinstalls the game, it registers GOG's compatibility database again, so just run the tool again. Until then, Ctrl+Shift+Esc still opens Task Manager while the game is running.
</details>

---

## FAQ

<details>
<summary><b>Does this work with the Steam or original CD version?</b></summary>

Untested. Those versions don't have GOG's compatibility database, so the stutter fix shouldn't be needed. The dgVoodoo2 and borderless parts may still help. Reports are welcome in [Issues](https://github.com/jaxin007/Unreal-2-The-Awakening-Modern-Fix/issues).
</details>

<details>
<summary><b>Why not just use real fullscreen?</b></summary>

On a modern system the game's exclusive fullscreen either crashes (without dgVoodoo2) or always ends up at 60 Hz (with it). A borderless window that covers the whole screen looks the same and runs at your desktop's refresh rate.
</details>

<details>
<summary><b>Why is the Alt+Tab fix optional, when the CPU fix is automatic?</b></summary>

The CPU fix happens inside the launcher. It needs no admin rights and changes nothing on your system. The Alt+Tab block, though, is a keyboard hook inside the game process that only Windows can stop applying. Stopping it means unregistering GOG's compatibility database: a system-wide change that needs administrator rights. So the installer asks, keeps a backup, and the uninstaller can put it back.
</details>

<details>
<summary><b>Does it touch my saves?</b></summary>

No. Only the files listed in [What gets changed](#what-gets-changed).
</details>

<details>
<summary><b>Multiplayer (XMP)?</b></summary>

`U2XMP.exe` isn't covered by this fix.
</details>

---

## Tested on

| | |
|---|---|
| OS | Windows 11 Pro 25H2 (build 26200) |
| GPU | NVIDIA GeForce RTX 5080 |
| CPU | AMD Ryzen 7 9800X3D |
| Display | 2560×1440 @ 360 Hz |
| Game | GOG *Unreal II: The Awakening Special Edition* (build "Mar 14 2003") |

Works on another setup? Doesn't? Please open an [issue](https://github.com/jaxin007/Unreal-2-The-Awakening-Modern-Fix/issues) with your Windows version, GPU and CPU.

## Credits

- **[dgVoodoo2](http://dege.fw.hu/dgVoodoo2/)** by **Dege**. It does all the graphics work. Its `D3D8.dll` and default `dgVoodoo.conf` are included **unmodified** in [`files/dgVoodoo2`](files/dgVoodoo2), as its redistribution terms allow: *"You can freely ship your game or game mod with unmodified individual dgVoodoo components (files) included."* The installer changes only the game's own copy of the config.

## License

The scripts in this repository are [MIT-licensed](LICENSE). The files in [`files/dgVoodoo2`](files/dgVoodoo2) belong to dgVoodoo2 (© 2013-2026 Dege). They're redistributed unmodified under dgVoodoo2's own terms and aren't covered by the MIT license.

*Unreal II: The Awakening* is © Epic Games, Inc. The screenshots and icon are from the game and are used only to identify it. This project isn't affiliated with or endorsed by Epic Games, Legend Entertainment or GOG.
