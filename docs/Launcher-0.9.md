# 0.9.0-alpha | Development build

Use only a disposable installation. Run Setup and select the game folder; choose Repair to upgrade a 0.8 test copy. Open the existing Play Dominion Wars shortcut or Play Dominion Wars.cmd. No changes are needed to your released installation.

- **Classic** is the default. Automatic graphics and focus support retain the 0.8 compatibility path.
- **Enhanced is broken and disabled.** Ghost cursors and an unexpected exit on Alt+Tab occurred with Enhanced 3D at 2x. The launcher blocks all Enhanced presets. Existing Enhanced selections fall back to Classic with Skip launcher off. Legacy command files are separate and should not be used to test Enhanced during normal play.
- **Native (experimental)** targets 1920x1080 and 2560x1440 primary desktops, 32-bit color and Direct3D 12. No desktop mode switch is requested. The intended layout is a full-width battlefield above the centered original HUD, with black lower corners.

Native prepares a separate copy in `.dw-native` on first play. Allow at least 550 MB free. It verifies 29 original files, generates the adaptive executable locally and uses a dedicated DDrawCompat build. No game executable or artwork is in the provider. The main executable is never replaced. Do not assume saves are shared: the working directories are separate and there is no synchronization. Verify actual save locations during play before using valued campaigns.

Save or Play remembers options. Hold Shift until the launcher appears to override Skip launcher. Restore defaults then Save returns to Classic. Diagnostics writes to `.dw-launcher`; review logs before sharing. Native rendering logs go to `%LOCALAPPDATA%\Dominion Wars Modernizer\Rendering`. The legacy Native Graphics command still means Windows Direct3D 9, not adaptive resolution.

Removal retains saves and changed files. Missing managed Native files are rebuilt on the next Native start. Changed Native files block that mode; keep a backup and use Classic. Do not delete the Native folder to troubleshoot.

## V2 artwork review (private only)

The first launch uses #053. For private review, pass -BackgroundId 24 (for example) to Launcher.ps1 to select .dw-background-024.png. Numbered images use LayoutFor in Launcher.ps1 for title origin, crop zoom and alignment, local shading and title scale. Missing candidates fall back to #053 and its layout. The title, subtitle and rules move together; the console stays fixed.

The launcher looks beside its script for optional .dw-background.png and .dw-title.png. They are independent. In the development copy only, .dw-hero.png is an alternate backdrop and .dw-title.bmp is the 800x600 original card (the launcher draws only the wordmark). A missing image falls back to a dark background or typeset title. Optional .dw-heading.ttf is loaded privately. No artwork or fonts are fetched at startup or included in the package.

Review sources: IntroDS9.bik (800x364, 30000/1001 fps; review sample N uses zero-based frame 60*N-30), ds9blt.blt group 001 image 003 palette 002, CD Setup.bmp, Stilkdog's SteamGridDB hero for game 25598 and Barlow Condensed Bold (OFL). No automatic extraction or background rotation in this build. Keep separate from release pending review.

## Native playtest (isolated 0.9.0-alpha, 2560x1440)

On the Windows 11 Radeon RX 6800 XT test system, the player confirmed save/load, Alt+Tab minimization, return by both Alt+Tab and taskbar, and screenshot capture. The launcher logged two minimize/return cycles, functional_ready=True and exit code 0. The Native save was in .dw-native. This does not establish cross-mode save isolation or compatibility on other systems.

## Native build details

NativeProvider.zip includes the staging script, graphics profile, manifest and an x86 DDrawCompat 0.7.1 derivative ([license](../payload/DDrawCompat-LICENSE.txt)). The build uses the project's November 2026 post-mission UI work with adaptive output, original art and no physical display switching. The Native DLL SHA-256 is `0592ad866e1d11f213dc2ffd95ce8d50dd7df83403c73fc58459146a167e831e`. Its separate rendering build tree is not included here.

## Remaining testing

Test Classic and Native on more systems, including menu positions, click targets, the HUD and cross-mode save isolation. Check dialogs and transitions at both supported resolutions. Leave Enhanced disabled until cursor rendering and focus recovery pass.
