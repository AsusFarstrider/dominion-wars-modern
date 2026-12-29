# Dominion Wars Modernizer

Install and play *Star Trek: Deep Space Nine – Dominion Wars* on a modern Windows PC.
The Modernizer sets up your own copy of the game, applies compatibility fixes and
lets you choose between the original presentation and experimental widescreen play.
Both use the original artwork, cinematics and game data.

**[Download Modernizer 0.9.0-alpha (.msi)](https://github.com/AsusFarstrider/dominion-wars-modern/releases/download/v0.9.0-alpha-msi/DominionWarsModernizer-0.9.0-alpha.msi)** · **[Download the official North American 1.01 → 1.04 patch (.exe, TrekCore)](https://gaming.trekcore.com/dominionwars/downloads/ds9dw1to4.exe)**

**Installing from CD or a mounted disc image?** Download both files. Leave `ds9dw1to4.exe` in Downloads and run the MSI. Setup opens the patch for you.
Already have the original game installed at 1.04? You only need the MSI.

[Release notes and MSI checksum](https://github.com/AsusFarstrider/dominion-wars-modern/releases/tag/v0.9.0-alpha-msi)

**Start with Classic.** It's the default and the most stable way to play.
Version 0.9 includes the compatibility fixes from 0.8 and the new graphical launcher.
You don't need an earlier release, Git, or the source code ZIP.

> [!WARNING]
> **Early alpha, single-player only.** Testing covers very few PCs. Results may
> vary with your GPU, driver, Windows build and monitor layout. Only the North
> American retail edition is supported. Back up your saves before upgrading or
> trying Native. **Enhanced is broken and disabled.**

[Install or upgrade](#how-to-install) · [Launcher settings](#launcher-settings) · [Save locations](#saved-games) · [Troubleshooting](#troubleshooting) · [Report a problem](#diagnostics-and-logs)

## How to install

Use a **64-bit Windows 10 or 11 PC**. Download **DominionWarsModernizer-0.9.0-alpha.msi**
above. Keep the MSI for repair or removal. Setup runs Windows
PowerShell for you. The default game folder is `%LOCALAPPDATA%\Dominion Wars`.
To open it after setup, press **Win+R**, paste the path and press **Enter**.

### Already using an older Modernizer?

Close the game and launcher, [back up your saves](#saved-games), then run the
MSI and click **Install**. Select your existing game folder, click **Next** and
review the repair. Use the MSI for maintenance going forward, not an older EXE.
This is a replacement for the withdrawn EXE installer, not an update to the game itself.

### Already have the original game installed?

If you have a complete, unmodified North American **1.04** installation, run
the MSI, click **Install** and select
the folder containing the original `ds9dw.exe`. Setup verifies the game before
adding the Modernizer. You can skip the disc and patch steps for installation.
If you're on 1.01, apply the official update first or install from disc into a new folder.

### Starting from a CD or disc image

You'll need your **North American retail CD** or a mounted image of it and
the **official North American 1.04 patch**.
The game and patch are not included.

1. On [TrekCore's downloads page](https://gaming.trekcore.com/dominionwars/downloads.html),
   choose **Official Patch (v1.01 to v1.04)**. Leave `ds9dw1to4.exe` in
   **Downloads** or select it with **Browse**. The incremental, European, German and missions
   patches are different files.
2. Insert the CD or mount your image. Close the original installer if it opens.
   Check File Explorer: the disc should appear as a **CD/DVD drive**. Any drive
   letter works. An ISO or a BIN/CUE pair works with a suitable mounting tool;
   Setup can't open an image file directly.
3. Double-click the MSI and click **Install**. Keep the suggested location or enter a new
   folder on a local drive. Click **Next**.
4. Confirm the drive and patch. Click **Rescan** if you just mounted the disc
   or **Browse** to locate the patch. Review the desktop shortcut option and
   click **Install**.
5. Finish the official patch wizard when it opens. It may be behind Setup.
   Return to Setup, wait for **Setup completed**, then click **Finish**.

Keep the disc inserted or mounted if the original game requires it during play.

## How to play

Open the **Dominion Wars** desktop shortcut or double-click **Play Dominion Wars.cmd**
in your game folder. Select a mode and click **Play**. Opening `ds9dw.exe`
directly skips the launcher's display and recovery checks.

| Mode | What to expect |
| --- | --- |
| **Classic** | Recommended for a campaign. Original rendering and compatibility fixes. The desktop may briefly switch to 1280×960 at startup. |
| **Native** | Experimental widescreen gameplay at your current desktop resolution. Requires a 1920×1080 or 2560×1440 primary display, Direct3D 12 and about 550 MB extra. Uses separate saves. |
| **Enhanced** | Greyed out. The 2× preset left ghost cursors and the game closed unexpectedly on Alt+Tab. An old Enhanced selection opens the launcher on Classic instead of auto-starting. |

Native uses the full width for the battlefield and keeps the original HUD centered
at the bottom. Black lower corners and side bars beside 4:3 menus are intentional.
Some menus or dialogs may appear small or off-center. If you can't reach a control,
exit and select Classic. Switching modes does **not** transfer your campaign.

**Pause manually before switching away.** Alt+Tab does not pause the game for you.
Return with Alt+Tab or the taskbar icon. For a screenshot, try **Print Screen** or
**Win+Shift+S** while the game has focus.

## Launcher settings

Use **Settings** in the launcher. You don't need a separate shortcut for each
graphics option. **Save** keeps your choices without starting the game; **Play**
also remembers the selected mode.

| Classic setting | When to change it |
| --- | --- |
| **Graphics** | Start with **Automatic**. **Windows Direct3D 9** uses the Windows default path. **Direct3D 9 on 12** requires Direct3D 12 and avoided exit crashes on the tested Radeon. |
| **Refresh rate** | Leave **Match desktop** selected, or try **Prefer 60 Hz** if startup is unreliable. This is a display preference, not a frame-rate cap. |
| **Alt+Tab and screenshots (Classic)** | Leave checked for normal play. The fix requires a supported 1280×960 startup mode. If you turn it off, avoid Alt+Tab. |

Native manages graphics and focus itself, so the Classic controls are unavailable
in that mode. **Enhancement** is disabled in both modes.

- **Skip launcher next time** starts your saved mode directly. To bring the
  launcher back, hold **Shift** while opening the shortcut until the window
  appears, then clear the checkbox.
- **Settings → Restore defaults → Save** selects Classic and turns off Skip
  launcher. It doesn't delete saves or repair files.
- **Diagnostics** checks the selected mode without starting the game.
  **About** shows the version and links to the project.

Setup prepares 12 backgrounds from your opening movie and reads the original
title from the game files. This took about 85 seconds on our test PC. The first
launch shows scene #053, then the launcher rotates scenes. If extraction fails,
you can still play with a plain background and text title.

## Saved games

**Classic and Native do not synchronize saves.** If a save seems to be missing,
check which mode you started. With the game closed, copy the `.sav` files from
each folder to separate backup folders so identically named saves don't overwrite
each other.

| Mode | Default save folder |
| --- | --- |
| Classic | `%LOCALAPPDATA%\Dominion Wars` |
| Native | `%LOCALAPPDATA%\Dominion Wars\.dw-native` |

For a custom installation, look in your game folder and its `.dw-native`
subfolder. Native creates its own copy on first play. **Don't delete that
folder to fix a launch problem.** Keep more than one save: an earlier AutoSave
reload failed once, although subsequent save and reload tests passed.

## Screenshots

These captures show the original game running with the Modernizer, before
Native widescreen was added.

![Fleet combat in Dominion Wars, with the original ship models and tactical HUD](docs/screenshots/fleet-combat.png)

<details>
<summary>Main menu and Steamrunner ship view</summary>

![Dominion Wars main menu showing official game version 1.04](docs/screenshots/main-menu.png)

![Steamrunner-class ship in a single-player mission with the original HUD](docs/screenshots/steamrunner-gameplay.png)

</details>

## Repair or remove the Modernizer

Close the game and launcher, back up your saves and any custom settings, then
open the same **MSI** again. Choose one action:

- **Repair** reinstalls the Modernizer files and keeps launcher preferences.
  It replaces custom edits to managed compatibility files. It can't restore
  missing original game data or damaged saves.
- **Remove** removes managed files, including unchanged Native
  runtime files and the unmodified desktop shortcut. It restores backed-up
  originals where available. **Your original game and saves stay on disk.**
  Modified files, logs and preferences may remain.

You can also start removal from **Windows Settings → Apps → Dominion Wars
Modernizer → Uninstall** after an MSI installation. Keep the game's
`.dw-modernizer` folder intact until removal is complete.

## Troubleshooting

### Setup can't find the disc or patch

Open the CD/DVD drive in File Explorer. Look for `data1.hdr`, `data1.cab`,
`data2.cab` and an `rs` folder. A folder copied from a CD isn't a mounted disc.
If the patch is rejected, check that you downloaded the **v1.01 to v1.04**
update. Setup checks the file's contents, not just its name.

### Setup looks stuck or the folder already exists

Copying from a CD can take several minutes. Check the stage, elapsed time and
taskbar for the separate patch wizard. A minute without measurable progress
triggers a warning, not a timeout. If Setup still can't finish, keep the
[installation log](#diagnostics-and-logs).

For a fresh install, use a new folder. If Setup offers to create a **Dominion Wars**
subfolder, check its path before continuing. For an existing Modernizer
installation, choose **Repair** instead. Don't delete an existing game folder.

### The game will not start

Close any other game session. Hold **Shift** while opening the shortcut and
try **Classic → Settings → Restore defaults → Save**, then **Play**. If
Classic reports a DirectX 12 device error, try **Windows Direct3D 9** under
**Graphics**. If files are missing, run [Repair](#repair-or-remove-the-modernizer).

If only Native fails, check the **primary** display's current resolution,
not just the monitor's maximum. Native also checks the original files and
its own copy. Missing managed Native files can be rebuilt on the next Native
start. Changed files are preserved and can block launch. Keep your saves,
copy the error and use Classic while investigating.

### The game will not return properly after Alt+Tab

In Classic, check that **Alt+Tab and screenshots (Classic)** is enabled.
A smaller fallback display mode can leave the game using its original focus
behavior, which can cause `DDERR_NOEXCLUSIVEMODE`. Avoid switching away
if that happens. In Native, report whether Alt+Tab and clicking the taskbar
icon behaved differently.

### My desktop stayed at the wrong resolution

Close the game and its launcher, and allow the automatic recovery helper to finish.
If needed, run **`Recover Dominion Wars Desktop.cmd`** in the installed game
folder. It attempts a guarded restore; it is not guaranteed. You can also restore
your preferred resolution in **Windows Settings → System → Display**.

### Windows shows a security warning

The installer, scripts and legacy helper are unsigned and may trigger SmartScreen or
antivirus warnings. Check that you obtained the MSI from this repository's
release page and retain the exact warning. Do not turn off antivirus or Windows
security protections to continue blindly; stop and report anything you cannot
verify.

### It worked before, but now fails

Windows updates, GPU drivers and monitor changes can affect compatibility.
Save the logs before trying again. Include what changed and whether the same
problem occurs in Classic.

<details>
<summary>Older command files and recovery tools</summary>

The alternate files in the game folder bypass Launcher V2. Use the graphical
settings for normal play.

- `Play Dominion Wars - Native Graphics.cmd` selects the Windows Direct3D 9
  path for **Classic**. Despite its name, it does **not** start Native widescreen.
- `Play Dominion Wars - Baseline.cmd` uses the stock wrapper without the
  focus fix. Avoid Alt+Tab when comparing it with Classic.
- The old Enhanced 3D, Sharper and Resource-saving commands bypass the
  disabled preset controls. **Avoid them**, especially Enhanced 3D.
- `Diagnose Dominion Wars.cmd` runs the Classic diagnostic path. For Native,
  select **Native → Diagnostics** in Launcher V2.

`Reset Dominion Wars Compatibility.cmd` backs up the game-specific INI, local
`DDrawCompat.ini` and game overlay, then applies the clean recipe and removes
those local overrides. `Undo Dominion Wars Compatibility Reset.cmd` restores
originals but refuses to overwrite newer file edits. Only one reset can be pending;
global DDrawCompat settings and Windows flags are untouched. Neither command
launches the game or changes the display. Repair is not an undo of custom settings.

</details>

## Diagnostics and logs

Before retrying, copy any logs from the failed run. **Diagnostics** replaces
`diagnostics.json` and opens the log folder on success. Classic reports
hardware, drivers, display modes and compatibility settings. Native reports
the primary display, resolution, Direct3D 12 availability and engine identifier.

| What happened | Where to look |
| --- | --- |
| Install, repair or removal | `%LOCALAPPDATA%\Dominion Wars Modernizer\InstallLogs` |
| Either launch mode | `.dw-launcher\launcher.log` and `.dw-launcher\diagnostics.json` in the game folder |
| Classic graphics | `DDrawCompat-ds9dw.log` in the game folder |
| Native graphics | `.dw-native\DDrawCompat-ds9dw.log` in the game folder |
| Native rendering | `%LOCALAPPDATA%\Dominion Wars Modernizer\Rendering` |
| Classic desktop recovery | `%LOCALAPPDATA%\Dominion Wars Modernizer\DisplayRecovery` |

[Report a problem on GitHub](https://github.com/AsusFarstrider/dominion-wars-modern/issues).
Include the Modernizer version, mode, Windows build, GPU and driver, primary
display resolution, monitor layout and scaling, disc edition and exact steps
that failed. For a misplaced Native menu, name the screen and include a
screenshot if possible. For a crash, note whether the desktop returned to normal.

Nothing is uploaded automatically. Review logs for personal paths and hardware
IDs before sharing. Don't upload game data, executables, disc images or patches.

## Compatibility and known limitations

| Test system | What worked |
| --- | --- |
| Windows 11, Ryzen 7 5800X, Radeon RX 6800 XT, three monitors | Several missions on the original compatibility path. In 0.9 Native at 2560×1440: Federation Mission 1, save/load, minimization, Alt+Tab and taskbar return, screenshot capture and clean exit. |
| Windows 10 Home build 19045, Core i5-3570K, GeForce GTX 670 | Original CD installation and a brief first mission on an earlier build. This was not a Native or Launcher V2 test. |

These are individual results, not a full campaign or hardware certification.
Native at 1920×1080 still needs wider testing. Intel integrated graphics,
hybrid laptops, HDR and unusual display layouts also need reports.
**Multiplayer is unsupported**, including LAN and direct IP. The multiplayer
menu has caused a crash.

## Technical information

Setup reconstructs the retail installation from the disc cabinets because
the original InstallShield installer is unreliable on 64-bit Windows. It runs
the owner's official updater and verifies the resulting 1.04 executable.

### Classic rendering and display recovery

The original QUANTUM renderer requests **800×600 at 16-bit color**. The
launcher's preferred **1280×960** desktop mode is a startup workaround for
mouse and display problems, not the internal rendering resolution. Classic
tests available modes and can fall back to smaller ones. Windows may move
windows or icons during the switch.

The game takes a broken non-power-of-two texture path on modern hardware,
leaving dimensions uninitialized. This produced invalid allocation requests and
a later null-pointer access. Re-advertising the old `D3DPTEXTURECAPS_POW2`
limitation sends it through its working power-of-two path.

The bundled stock **DDrawCompat 0.7.1** profile is:

```ini
EnableDDrawCompat = on
FullscreenMode = borderless
DisplayAspectRatio = app
PalettizedTextures = on
CompatFixes = singlemonitor
CapsPatches = D3DDEVICEDESC.dpcTriCaps.dwTextureCaps|=0x2
ForceD3D9On12 = on
```

Palettized emulation supplies the expected 8-bit texture format; `singlemonitor`
avoids the game's old secondary-monitor selection behavior. The translated
graphics path avoids reproduced AMD legacy-driver exit faults on the RX 6800 XT.
See [compatibility findings](docs/COMPATIBILITY.md) for crash evidence, the
historical wrapper discovery, input limitations and activation-order analysis.

**Automatic** keeps the current graphics profile unless it requires Direct3D 12
and the default adapter can't create a device. In that case it switches to the
Windows default Direct3D 9 path. It doesn't guess by GPU brand or retry crashes.

On supported launches Classic temporarily applies the verified
[focus wrapper and profile](third_party/DDrawCompat-focus/README.md).
The launcher restores the prior files on exit and checks for interrupted
sessions on the next Classic launch. Keep `.dw-launcher` backups if a recovery
conflict is reported.

Classic starts a separate recovery helper before changing the display. If the
launcher closes unexpectedly, the helper waits for the game to exit before
attempting a restore. It checks the monitor, resolution and position to avoid
overwriting later changes. It doesn't run after a reboot or restore window
positions.

### Native rendering

Native verifies 29 original files and builds a separate runtime in
`.dw-native` using the player's own 1.04 executable. It never replaces the
original executable. A dedicated DDrawCompat build uses Direct3D 9 on 12 and
the current 32-bit primary display at 1920×1080 or 2560×1440. Native doesn't
request a desktop mode switch. It minimizes after sustained focus loss and
excludes recognized Windows screenshot tools.

The launcher uses **Native** for widescreen mode. In older command-line
options, `-GraphicsBackend Native` means Windows Direct3D 9 instead.
See the [Launcher V2 guide](docs/Launcher-0.9.md) for runtime and test details.

<details>
<summary>Advanced PowerShell usage</summary>

Use Windows PowerShell from the **extracted source code folder**. These examples
are for an existing, unmodified and structurally complete North American 1.04
installation; the ordinary CD workflow above does not need commands.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\installer\DominionWarsModernizer.ps1 Status -Destination 'C:\Games\Dominion Wars'
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\installer\DominionWarsModernizer.ps1 Install -SourcePath 'C:\Games\Dominion Wars' -Destination 'C:\Games\Dominion Wars'
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\installer\DominionWarsModernizer.ps1 Repair -Destination 'C:\Games\Dominion Wars'
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\installer\DominionWarsModernizer.ps1 Uninstall -Destination 'C:\Games\Dominion Wars'
```

Use your actual path. An installed 1.01 tree is not accepted directly: update it
with the official patch first or use the mounted-media workflow.
Repair requires the known 1.04 executable and Modernizer state; it cannot repair
arbitrary game assets. Removal preserves later changes without an original
backup, so a backend-modified INI may remain. `-NoDesktopShortcut` opts out of
shortcut changes, and `Get-Help .\installer\DominionWarsModernizer.ps1 -Detailed` lists parameters.

From the **installed game folder**, advanced launcher examples include:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Launch-DominionWars.ps1 -GraphicsBackend Profile
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Launch-DominionWars.ps1 -Width 1024 -Height 768 -NoResolutionFallback
```

</details>

### Development and testing

The repository separates [launcher and runtime files](src/), [setup and maintenance](installer/),
[build scripts](build/), [tests](tests/) and [third-party notices and patches](third_party/).
These are source paths, not folders to copy into the game. The MSI still places the
launcher and compatibility files alongside `ds9dw.exe`.

- [Dated validation and unresolved investigations](docs/TESTING.md)
- [Technical compatibility findings](docs/COMPATIBILITY.md)
- [New-system testing guide](docs/NEW-SYSTEM-TESTING.md)
- [Broader-hardware work and developer checks](docs/PORTABILITY.md)
- [Release notes](RELEASE-NOTES.md)
- [Source manifest](build/MANIFEST.json) · [MSI build script](build/Build-Msi.ps1) (run with PowerShell 7 on Windows: `pwsh -NoProfile -File .\build\Build-Msi.ps1`)

The accepted NA 1.04 executable SHA-256 is:

```text
03C20A3535D0209111FF9F3B90EBA403E059DF2BE7E784D2746ABF1535C1BE6A
```

## Release history

**December 29, 2026 — Version 0.9.0-alpha restored**

We temporarily withdrew the 0.8 and 0.9 installers after Microsoft Defender flagged them. Microsoft reviewed the submitted 0.9.0-alpha EXE, determined that the submitted files did not meet its criteria for malware or potentially unwanted applications, and removed the detection.

We republished 0.9.0-alpha as a Windows Installer (MSI) package. With Microsoft Defender enabled, the developer downloaded the MSI from GitHub, installed the game and launched it successfully without a Defender warning.

## Legal information and credits

This is an independent fan compatibility project, not affiliated with or endorsed
by the game's developers, publishers or rights holders. It distributes **no game
assets, official patch, modified game executable, no-CD patch or DRM bypass**.
You must supply legitimate original media and the required patch.

- **DDrawCompat 0.7.1:** Narzoul's compatibility wrapper. The bundled license is
  [included here](src/payload/DDrawCompat-LICENSE.txt);
  [upstream source](https://github.com/narzoul/DDrawCompat).
- **Native (0.9):** a separate DDrawCompat 0.7.1 derivative with
  adaptive rendering and original UI positioning, under the same BSD Zero
  Clause license. [Native build details](docs/Launcher-0.9.md).
- **Classic DDrawCompat focus build:** game-specific revision 3b, separately
  hash-pinned, with its BSD Zero Clause license, source patch and
  [build/provenance record](third_party/DDrawCompat-focus/README.md).
- **i6comp v0.20:** created by fOSSiL and updated by Morlac; the bundled helper is
  hash-verified. Its headers authorize use with proper credit; the
  [attribution and authorization text](src/payload/tools/I6COMP-LICENSE.txt) accompany it.
- **Jiri Dvorak's historical wrapper/source:** research provenance for the broken
  texture path and POW2 workaround. That wrapper binary, source and game code
  are not shipped in this project.
- **BOLT archive format:** the title reader uses format research informed by [heinermann/BOLTextract](https://github.com/heinermann/BOLTextract). The movie decoder comes from your own game installation.
- **Modernizer source:** [MIT License](LICENSE.txt).
