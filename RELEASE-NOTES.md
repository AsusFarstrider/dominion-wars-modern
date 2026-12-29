# 0.9.0-alpha prerelease

- Launcher V2 adds mode selection, preferences, diagnostics and Shift to bypass automatic play.
- Classic is the default and most stable way to play. It includes the 0.8 compatibility fixes.
- Experimental Native supports 1920×1080 and 2560×1440 with Direct3D 12. Allow 550 MB for a separate game copy. Saves are not synchronized. Some menus and dialogs may be off-center or small.
- Enhanced is disabled after ghost cursors and an Alt+Tab failure. Previously saved Enhanced settings reopen the launcher on Classic.
- Download DominionWarsModernizer-0.9.0-alpha.msi. Close the game, back up saves and click Install. Select your existing 1.04 game folder or install from original North American media and the official 1.04 patch. No earlier Modernizer version is required.
- The MSI replaces the withdrawn EXE. Install, Repair and Remove now manage the game fixes and setup tools together. Remove keeps the original game and saves.
- The desktop shortcut opens the launcher without a console. Setup extracts 12 scenes and the title locally from your game. Allow a few minutes on first install.

**December 29, 2026 — Version 0.9.0-alpha restored**

We temporarily withdrew the 0.8 and 0.9 installers after Microsoft Defender flagged them. Microsoft reviewed the submitted 0.9.0-alpha EXE, determined that the submitted files did not meet its criteria for malware or potentially unwanted applications, and removed the detection.

We republished 0.9.0-alpha as a Windows Installer (MSI) package. With Microsoft Defender enabled, the developer downloaded the MSI from GitHub, installed the game and launched it successfully without a Defender warning.

# 0.7.0-alpha prerelease

- Normal launches now automatically select the existing exact focus wrapper for
  the verified North American 1.04 game with a driver-tested 1280×960 startup mode
  and baseline visuals. This targets Alt+Tab/taskbar return and Windows capture
  overlays, including Print Screen when Windows assigns it to clipping.
- `Play Dominion Wars - Baseline.cmd` explicitly opts out and keeps stock focus
  behavior. Auto also retains stock behavior for smaller display fallbacks,
  nonbaseline visual presets and unsupported executable identities. Explicit
  `Enabled` and the existing `Experimental` alias require the focus fix.
- Adapted the remaster launcher's stale Alt/Windows-key recovery for the original
  executable: exact process/file/window checks, read-only input-state access,
  physical-key and foreground rechecks, and game-only release messages. No
  initial-focus input injection, global input, memory writes or 32-return cutoff.
- Existing profile/DLL backups, interrupted-session recovery, capability-based
  graphics selection and desktop restoration remain in place. No graphics binary,
  game executable, asset or system screenshot preference is changed by this update.

Automated checks cover default selection, explicit opt-out, stock fallbacks,
keyboard policy/polling, longer repeated focus cycles, failure isolation and
cleanup. Existing transaction and fixture suites were rerun. The latest Windows
11 / RX 6800 XT session used the normal Auto launcher, logged four stale-Alt
repairs, exited with code 0 and restored the exact stock wrapper/profile. The
owner supplied menu/gameplay screenshots, now included in the README. The exact
capture shortcut and complete focus/input/save-load checklist were not separately
confirmed; broader GPU and longer-session testing remain required. Existing
0.6.0-alpha assets are unchanged.

Download `dominion-wars-modernizer-0.7.0-alpha.zip`, extract all files, supply your
original North American media or mounted image and official patch, then run
`Install Dominion Wars.cmd`. Existing default-location installations can use
`Repair Dominion Wars.cmd` from the new extracted package to update managed
compatibility files; back up customizations first. This is still an early alpha.

---

# 0.6.0-alpha prerelease

Installer reliability update; existing game launchers, compatibility profiles and
graphics binaries are unchanged from 0.5.0-alpha.

- Explicit installation stages and approximately five-second activity reports.
  Hash/copy operations report measured bytes and elapsed time. Extraction reports
  observed output bytes; a sixty-second lack of byte changes is a warning, not
  a definitive hang diagnosis or an automatic timeout.
- Cabinet extraction runs without an inherited interactive console, with closed
  stdin and concurrent stdout/stderr capture. File work also runs independently
  of console output; selected console text can still pause visible reporting.
- Installer revision `console-guard-2` attempts to disable console QuickEdit
  during install/repair/removal, restoring the prior mode afterward while
  preserving later changes. Ctrl+C and global console preferences are untouched.
- Persistent install/repair/removal logs under
  `%LOCALAPPDATA%\Dominion Wars Modernizer\InstallLogs`, outside temporary staging.
- An explicit completion marker prevents an exit-zero interruption from being
  displayed as successful installation by `Install Dominion Wars.cmd`.
- Worker cleanup waits for owned I/O/helper termination before staging removal.
  The interactive official updater retains its normal prompts and is not killed
  automatically; close it to cancel that stage.

Forty-four new automated activity, entry-point and media-fixture checks passed,
along with existing launcher/focus/profile/shortcut and fixture lifecycle suites.
The cabinet test uses real private cabinet copies but placeholder resource files
and a substituted patch step; it is not an end-to-end official updater test.
The initial physical-CD candidate completed after Esc released a selection-related
pause near the shortcut stage. The new guard has seventeen additional automated
checks; its target-computer mouse-click/focus test passed, with continuous
heartbeats for 20.2 seconds and exact original-console-mode restoration. Mounted-image and
keyboard Ctrl+C candidate tests remain pending. See [TESTING.md](docs/TESTING.md). No universal compatibility claim or
claim that the original stall's precise cause has been established is made.

The published 0.5.0-alpha package received a brief first-mission pass on Windows
10 / i5-3570K / GTX 670, but its physical-CD installer stalled and needed user
intervention. This is not a clean installer pass or longer-session validation.

---

# 0.5.0-alpha prerelease

At the original 0.5.0-alpha publication, testing covered one Windows 11 / AMD
RX 6800 XT / three-monitor configuration; Intel/NVIDIA testing had not yet been
performed. Later Windows 10 / Intel / NVIDIA results are recorded above and in
[TESTING.md](docs/TESTING.md). This is not a universal Windows compatibility fix.

## Changes

- Separately selected **Play Dominion Wars - Experimental Alt-Tab.cmd** launcher.
  It uses the exact hash-pinned focus wrapper tested on the AMD system. The normal
  desktop shortcut retains stock DDrawCompat and the baseline behavior.
- Per-run DLL/profile swap with verified backups, atomic replacement, normal-exit
  restoration and next-launch recovery after interruption. Later changes/deletions
  are preserved rather than silently overwritten. Repair/removal recognize pending
  swaps, and both bundled DLLs are hash-checked before installation.
- Source patch, upstream license and build provenance for the optional wrapper.
- A new-system testing guide and a manifest-verified release builder. Candidate
  runtime files match the successfully tested package; final changes are documentation.

## Tested and still uncertain

The fresh extracted package's normal launcher passed the user's mission/save-load/
normal-quit check. The optional launcher received an overall pass; logs confirm
two minimize/return cycles, exit code 0, desktop cleanup, exact restoration of the
stock DLL/profile and removal of its recovery record. Automated launcher, focus
transaction, repair/removal, profile/recovery, visual-preset and shortcut checks passed.

Both original and game-native physical modes were 2560x1440@165, so real changes
between different physical resolutions remain untested. The launcher's 1280x960
mode is for initialization; stock DDrawCompat can restore the physical desktop
during startup. Individual screenshot shortcuts were not separately itemized in
the packaged pass. Longer focus-mode sessions, other GPUs and fresh CD installs
on other systems are the next tests. See [TESTING.md](docs/TESTING.md).

## Using the candidate

Extract the complete release ZIP, supply a legitimate North American retail CD
**or a mounted image of your own CD**, plus the official North American 1.04 patch,
then run **Install Dominion
Wars.cmd**. Game assets, the official patch, modified game executables and DRM
bypasses are not included. No Git or development tools are needed.

The image must appear as a Windows CD/DVD drive. ISO or BIN/CUE can be used with
a suitable mounting tool; the modernizer does not mount images or read raw image
files. Any drive letter is accepted. Download the attached
`dominion-wars-modernizer-0.5.0-alpha.zip`, not GitHub's automatically generated
source archives.

Start with the normal desktop shortcut. After it works, try the separately named
experimental launcher in the installed game folder. **Pause manually before
switching away; automatic pause does not work.** The optional mode requires the
verified NA 1.04 executable and a driver-tested 1280x960 initialization mode, and
does not combine with visual presets. The normal baseline still has its known
Alt+Tab restore failure.

For the Intel/NVIDIA machine, follow [new-system testing](docs/NEW-SYSTEM-TESTING.md)
and preserve logs before another run overwrites them. The later Windows 10 /
Intel / NVIDIA installation/startup checks do not establish equivalent optional
focus-mode or extended-play coverage. Close the game before repair/removal;
back up intentional configuration edits before repair resets packaged files.
