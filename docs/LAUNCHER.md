# Launcher contract (0.8 alpha)

For Launcher V2, see the [0.9 launcher guide](Launcher-0.9.md). The contract below describes 0.8.

Setup installs every compatibility component. The desktop shortcut calls
`Play Dominion Wars.cmd`, which starts `Launch-DominionWars.ps1`. Keep that
entry point stable when adding the graphical front end. The front end should
choose settings and call the same launch engine, not duplicate its display,
focus, backup or crash-recovery logic.

The regular launch reads optional UTF-8 JSON in the game folder at
`.dw-launcher/settings.json`. Setup never creates, overwrites or removes it.
Installer ownership and file hashes live separately in `.dw-modernizer/state.json`.

```json
{"Schema":1,"Graphics":"Auto","Focus":"Auto","Visual":"Baseline","Refresh":0}
```

- Graphics: Auto (respects the existing profile and checks D3D12 availability),
  Native or D3D9On12. Explicit backend selection can update the local INI.
- Focus: Auto (Alt+Tab and screenshots when supported) or Baseline (stock).
- Visual: Baseline, Sharper, Enhanced3D or ResourceSaving. Experimental presets
  use stock focus behavior.
- Refresh: 0 (desktop preference) or 60 (prefer 60 Hz).

Missing or invalid settings use the ordinary launch defaults. Explicit launch
options bypass the entire preference file so alternate shortcuts remain usable.
The JSON reader exists now; a future settings UI should write atomically and
preserve unsupported newer schemas. Do not use this file for executable paths
or script commands. Resolution selection is deferred: 1280x960 is the preferred
startup mode, not a claim about internal rendering. Adaptive output needs its
own validated capabilities and a fallback to the original game.

## Build and check Setup

Run `powershell.exe -NoProfile -File .\build\Build-Setup.ps1` on Windows with the
.NET Framework 4.x compiler. It builds the manifest-checked source ZIP and
embeds it in a Windows executable. Only the EXE is needed to run Setup.
`DominionWarsSetup.exe /verify` verifies extraction and initializes the wizard
without showing it. The embedded digest checks corruption, not publisher identity.
The EXE is unsigned. Windows PowerShell 5.1 and Windows Forms are required.

EXE installation stores a maintenance copy in the game's .dw-modernizer
directory. Windows Apps entries are scoped to the user and game path.
Removal requires interactive confirmation. The ZIP command files remain
available for troubleshooting and do not register a new Windows Apps entry.
