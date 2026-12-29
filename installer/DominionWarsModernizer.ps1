[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateSet('Status', 'Discover', 'CheckPatch', 'CheckMedia', 'Install', 'Repair', 'Uninstall')]
    [string]$Action,

    [string]$SourcePath,

    [string]$MediaPath,

    [string]$PatchPath,

    [string]$CabExtractorPath,

    [string]$Destination = (Join-Path $env:LOCALAPPDATA 'Dominion Wars'),

    [string]$LogDirectory = (Join-Path $env:LOCALAPPDATA 'Dominion Wars Modernizer\InstallLogs'),

    # Internal handshake with the .cmd entry point: process exit code alone is
    # insufficient evidence of success after console interruption.
    [string]$CompletionMarker,
    [string]$MaintenanceSetup,
    [Threading.CancellationToken]$CancellationToken = [Threading.CancellationToken]::None,

    [switch]$NonInteractive,

    [switch]$NoDesktopShortcut
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$script:ProductVersion = '0.9.0-alpha'
# Installed setup keeps payload beside the engine; a checkout keeps it under src.
$script:PayloadRoot = Join-Path $PSScriptRoot 'payload'
if ((Split-Path $PSScriptRoot -Leaf) -eq 'installer' -and ![IO.Directory]::Exists($script:PayloadRoot)) {
    $script:PayloadRoot = Join-Path (Split-Path $PSScriptRoot -Parent) 'src\payload'
}
Import-Module (Join-Path $script:PayloadRoot 'DominionWarsInstall.psm1') -Force
$script:Exe101Hash = '62EB159F40CE580308130DD223ABF12A1EF9A00C2BD93B76ABEFF1FC1044CB25'
$script:Exe104Hash = '03C20A3535D0209111FF9F3B90EBA403E059DF2BE7E784D2746ABF1535C1BE6A'
$script:PatchHash = 'BB938C4CD1CC8484D5F14978065FB96431843A5304C5078D65F0C32706F904EC'
$script:CabExtractorHash = '1181AE0DADA52EA5A5990D11F966E5986BF0A01614D2D5E5AD63B7C79E29FA29'
$script:DDrawCompatHash = 'F75F0AC48D2782F225C483DC2F1142303A513E8DD8A60793891ADE89F64755EA'
$script:FocusWrapperHash = '3AA11B1C81A21C6EF5FB85D2DC31DEEC7EB8217F637094E9ED7B9F6D6BC90490'
$script:CabHashes = [ordered]@{
    'data1.hdr' = '36342573E789423B515E9492DEC33B2DF314BE93B2473CD74D88D890B204544A'
    'data1.cab' = 'A3A08ED1D8AC74FB70FE4D498C4C3BBFFF229F23E512B80A731F78BA8D3CD185'
    'data2.cab' = '89E03CDB1169C103811E44A6A45755954C1E5A450A08610E2CEF2A784DA98A5F'
}
$script:ManagedNames = @(
    'WindowHost.exe',
    'ddraw.dll',
    'DDrawCompat-Focus.dll',
    'DominionWarsFocus.psm1',
    'Play Dominion Wars - Experimental Alt-Tab.cmd',
    'DDrawCompat-ds9dw.ini',
    'DDrawCompat-LICENSE.txt',
    'Launch-DominionWars.ps1',
    'Launcher.ps1',
    'LauncherSettings.ps1',
    'Launch-Native.ps1',
    'NativeOriginals.json',
    'NativeRuntime.ps1',
    'NativeProvider.zip',
    'Play Dominion Wars.cmd',
    'DominionWarsLauncher.psm1',
    'Play Dominion Wars - Native Graphics.cmd',
    'Play Dominion Wars - D3D9On12 Graphics.cmd',
    'Diagnose Dominion Wars.cmd',
    'Restore-DominionWarsDesktop.ps1',
    'Recover Dominion Wars Desktop.cmd',
    'Play Dominion Wars - 60 Hz.cmd',
    'Reset Dominion Wars Compatibility.cmd',
    'Undo Dominion Wars Compatibility Reset.cmd',
    'Play Dominion Wars - Baseline.cmd',
    'Play Dominion Wars - Sharper.cmd',
    'Play Dominion Wars - Enhanced 3D.cmd',
    'Play Dominion Wars - Resource-saving.cmd'
)

$script:HasHost = [IO.File]::Exists((Join-Path $script:PayloadRoot 'WindowHost.exe'))
if (!$script:HasHost) { $script:ManagedNames = @($script:ManagedNames | Where-Object {$_ -ne 'WindowHost.exe'}) }

function Get-NormalizedPath {
    param([Parameter(Mandatory = $true)][string]$Path)
    $full = [System.IO.Path]::GetFullPath($Path)
    $root = [System.IO.Path]::GetPathRoot($full)
    if ($full -eq $root) { return $root }
    return $full.TrimEnd([System.IO.Path]::DirectorySeparatorChar)
}

function Get-Sha256 {
    param([Parameter(Mandatory = $true)][string]$Path)
    $stream = [IO.File]::OpenRead($Path)
    $algorithm = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($algorithm.ComputeHash($stream)).Replace('-', '') }
    finally { $algorithm.Dispose(); $stream.Dispose() }
}

function Assert-GameNotRunning {
    param([string]$GameRoot)
    foreach ($process in @(Get-Process -Name ds9dw -ErrorAction SilentlyContinue)) {
        try { $runningRoot = Split-Path -Parent $process.Path }
        catch { throw 'Cannot inspect a running Dominion Wars process. Close the game before modifying an installation.' }
        if (-not $runningRoot -or (Get-NormalizedPath $runningRoot) -eq $GameRoot -or
            (Get-NormalizedPath $runningRoot) -eq (Join-Path $GameRoot '.dw-native')) {
            throw 'Close Dominion Wars before installing, repairing, or removing compatibility files in this directory.'
        }
    }
}

function Get-GameVersion {
    param([Parameter(Mandatory = $true)][string]$GameRoot)

    $exe = Join-Path $GameRoot 'ds9dw.exe'
    if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) {
        throw "No ds9dw.exe was found in '$GameRoot'."
    }

    $hash = Get-Sha256 $exe
    switch ($hash) {
        $script:Exe101Hash { return [pscustomobject]@{ Version = '1.01'; Hash = $hash } }
        $script:Exe104Hash { return [pscustomobject]@{ Version = '1.04'; Hash = $hash } }
        default { return [pscustomobject]@{ Version = 'unknown'; Hash = $hash } }
    }
}

$script:DiscResources = @(
    'rs\Bolts\ds9blt.blt',
    'rs\Bolts\ds9dat.blt',
    'rs\Bolts\ds9media.blt',
    'rs\Video\IntroDS9.bik'
)

function Assert-CompleteGameTree {
    param([Parameter(Mandatory = $true)][string]$GameRoot)

    $required = @(
        'ds9dw.exe',
        'binkw32.dll',
        'rs\Missions\shipcapt.mis'
    ) + $script:DiscResources
    $missing = @($required | Where-Object {
        -not (Test-Path -LiteralPath (Join-Path $GameRoot $_) -PathType Leaf)
    })
    if ($missing.Count -gt 0) {
        throw "The game tree is incomplete. Missing: $($missing -join ', ')"
    }
}

function Assert-FileHash {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Expected,
        [Parameter(Mandatory = $true)][string]$Description,
        [switch]$ReportProgress
    )
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "$Description was not found: '$Path'."
    }
    $actual = if ($ReportProgress) { Get-DWInstallFileHash -Path $Path -Label "Verifying $Description" -CancellationToken $CancellationToken } else { Get-Sha256 $Path }
    if ($actual -ne $Expected) {
        throw "$Description has an unexpected SHA-256 hash ($actual). Expected $Expected."
    }
}

function Assert-RetailMedia {
    param([Parameter(Mandatory=$true)][string]$MediaRoot, [switch]$Quick)

    # During discovery and review, read only the small header and file metadata.
    foreach ($entry in $script:CabHashes.GetEnumerator()) {
        $file = [IO.Path]::Combine($MediaRoot, $entry.Key)
        if ($Quick -and $entry.Key -ne 'data1.hdr') {
            if (-not [IO.File]::Exists($file)) { throw "Missing retail disc file: $file" }
        } else {
            Assert-FileHash -Path $file -Expected $entry.Value -Description "retail disc $($entry.Key)" -ReportProgress:(-not $Quick)
        }
    }
    foreach ($name in $script:DiscResources) {
        if (-not [IO.File]::Exists([IO.Path]::Combine($MediaRoot, $name))) {
            throw "Missing retail disc resource: $name"
        }
    }
}

function Find-RetailMedia {
    foreach ($drive in [System.IO.DriveInfo]::GetDrives()) {
        try {
            if ($drive.DriveType -ne [System.IO.DriveType]::CDRom) { continue }
            if (-not $drive.IsReady) { continue }
            $root = $drive.RootDirectory.FullName
            Assert-RetailMedia $root -Quick
            return $root
        }
        catch { continue }
    }
    return $null
}

function Select-File {
    param(
        [Parameter(Mandatory = $true)][string]$Title,
        [Parameter(Mandatory = $true)][string]$Filter
    )
    if ($NonInteractive) { return $null }
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    $dialog.Title = $Title
    $dialog.Filter = $Filter
    $dialog.CheckFileExists = $true
    $dialog.Multiselect = $false
    if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        return $dialog.FileName
    }
    return $null
}

function Resolve-OfficialPatchPath {
    param([string]$RequestedPath)

    if ($RequestedPath) { return Get-NormalizedPath $RequestedPath }
    $profile = [Environment]::GetFolderPath('UserProfile')
    $candidates = @(
        (Join-Path $PSScriptRoot 'ds9dw1to4.exe'),
        $(if ($env:DW_SETUP_SOURCE) { Join-Path $env:DW_SETUP_SOURCE 'ds9dw1to4.exe' }),
        (Join-Path (Get-Location).Path 'ds9dw1to4.exe'),
        (Join-Path $profile 'Downloads\ds9dw1to4.exe'),
        (Join-Path ([Environment]::GetFolderPath('Desktop')) 'ds9dw1to4.exe')
    ) | Select-Object -Unique
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf) -and
            (Get-Sha256 $candidate) -eq $script:PatchHash) {
            return Get-NormalizedPath $candidate
        }
    }
    if ($Action -eq 'Discover') { return $null }
    $selected = Select-File -Title 'Select the official Dominion Wars 1.04 patch' `
        -Filter 'Dominion Wars 1.04 patch (ds9dw1to4.exe)|ds9dw1to4.exe|Programs (*.exe)|*.exe'
    if (-not $selected) { throw 'The official 1.04 patch was not selected.' }
    return Get-NormalizedPath $selected
}

function Resolve-CabExtractorPath {
    param([string]$RequestedPath)

    $resolved = if ($RequestedPath) {
        Get-NormalizedPath $RequestedPath
    }
    else {
        Get-NormalizedPath (Join-Path $script:PayloadRoot 'tools\i6comp.exe')
    }
    Assert-FileHash -Path $resolved -Expected $script:CabExtractorHash `
        -Description 'Bundled InstallShield 6 cabinet extractor (i6comp v0.20)'
    return $resolved
}

function Invoke-CabExtraction {
    param(
        [Parameter(Mandatory = $true)][string]$Extractor,
        [Parameter(Mandatory = $true)][string]$Cabinet,
        [Parameter(Mandatory = $true)][int]$Index,
        [Parameter(Mandatory = $true)][string]$OutputPath
    )
    Invoke-DWInstallHelper -Executable $Extractor -Arguments @('e', '-o', $Cabinet, [string]$Index, $OutputPath) `
        -ExpectedOutput $OutputPath -CancellationToken $CancellationToken -Label "Extracting $(Split-Path -Leaf $OutputPath) (cabinet index $Index)"
}

function Invoke-OfficialPatch {
    param(
        [Parameter(Mandatory = $true)][string]$Patch,
        [Parameter(Mandatory = $true)][string]$GameRoot
    )

    Assert-FileHash -Path $Patch -Expected $script:PatchHash -Description 'Official 1.04 patch'
    Write-DWInstallEvent 'The official Dominion Wars 1.04 updater will open now. Complete its prompts; the modernizer will verify the result afterward.'
    Write-DWInstallEvent 'Waiting for user interaction is normal here. To cancel this stage, close the official updater and wait for it to exit.'
    $CancellationToken.ThrowIfCancellationRequested()
    $process = Start-Process -FilePath $Patch -ArgumentList @(('"' + $GameRoot + '"')) `
        -WorkingDirectory $GameRoot -PassThru
    try {
        $patchStarted = [DateTime]::UtcNow; $lastReport = $patchStarted
        while (-not $process.WaitForExit(200)) {
            if (([DateTime]::UtcNow - $lastReport).TotalSeconds -ge 5) {
                Write-DWInstallEvent ("Waiting for official updater to finish; check its window for prompts. Elapsed {0:N0}s; no automatic timeout." -f ([DateTime]::UtcNow - $patchStarted).TotalSeconds)
                $lastReport = [DateTime]::UtcNow
            }
        }
        $process.Refresh()
        if ($process.ExitCode -ne 0) {
            throw "The official patch exited with code $($process.ExitCode)."
        }
    }
    finally {
        # Never delete staging underneath a still-running interactive updater.
        if (-not $process.HasExited) { $process.WaitForExit() }
        $process.Dispose()
    }
    Write-DWInstallEvent 'Official updater exited; verifying the resulting executable.'
    $game = Get-GameVersion $GameRoot
    if ($game.Version -ne '1.04') {
        throw "The patch did not produce the verified 1.04 executable (found $($game.Hash))."
    }
}

function New-GameTreeFromMedia {
    param(
        [Parameter(Mandatory = $true)][string]$MediaRoot,
        [Parameter(Mandatory = $true)][string]$Patch,
        [Parameter(Mandatory = $true)][string]$Extractor,
        [Parameter(Mandatory = $true)][string]$Target
    )

    if (Test-Path -LiteralPath $Target) {
        throw "Destination already exists: '$Target'."
    }
    Assert-RetailMedia $MediaRoot
    if (-not (Test-Path -LiteralPath $Extractor -PathType Leaf)) {
        throw "InstallShield 6 cabinet extractor was not found: '$Extractor'."
    }

    $parent = Split-Path -Parent $Target
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    $stage = Join-Path $parent ('.dw-media-stage-' + [guid]::NewGuid().ToString('N'))
    $extract = Join-Path $stage '.cab-extract'
    try {
        New-Item -ItemType Directory -Path $stage,$extract | Out-Null
        Copy-DWInstallTree -Source (Join-Path $MediaRoot 'rs') -Destination (Join-Path $stage 'rs') -CancellationToken $CancellationToken
        if (Test-Path -LiteralPath (Join-Path $MediaRoot 'readme.txt')) {
            Copy-Item -LiteralPath (Join-Path $MediaRoot 'readme.txt') -Destination $stage
        }

        $cabinet = Join-Path $MediaRoot 'data1.cab'
        $cabFiles = @(
            @{ Index = 39; Name = 'ds9dw.exe' },
            @{ Index = 40; Name = 'binkw32.dll' },
            @{ Index = 41; Name = 'gizmolog.ico' },
            @{ Index = 42; Name = 'GameSpy.ico' },
            @{ Index = 47; Name = 'shipcapt.mis' }
        )
        foreach ($item in $cabFiles) {
            Invoke-CabExtraction -Extractor $Extractor -Cabinet $cabinet `
                -Index $item.Index -OutputPath (Join-Path $extract $item.Name)
        }
        foreach ($name in @('ds9dw.exe', 'binkw32.dll', 'gizmolog.ico', 'GameSpy.ico')) {
            Move-Item -LiteralPath (Join-Path $extract $name) -Destination (Join-Path $stage $name)
        }
        New-Item -ItemType Directory -Path (Join-Path $stage 'rs\Missions') -Force | Out-Null
        Move-Item -LiteralPath (Join-Path $extract 'shipcapt.mis') `
            -Destination (Join-Path $stage 'rs\Missions\shipcapt.mis')
        Remove-Item -LiteralPath $extract -Recurse -Force

        Write-DWInstallEvent 'Verifying reconstructed retail installation.'
        $CancellationToken.ThrowIfCancellationRequested()
        Assert-CompleteGameTree $stage
        $retail = Get-GameVersion $stage
        if ($retail.Version -ne '1.01') {
            throw "Media reconstruction did not produce the verified 1.01 executable ($($retail.Hash))."
        }
        Invoke-OfficialPatch -Patch $Patch -GameRoot $stage
        Write-DWInstallEvent 'Verifying patched game files before committing the game directory.'
        $CancellationToken.ThrowIfCancellationRequested()
        Assert-CompleteGameTree $stage
        Move-Item -LiteralPath $stage -Destination $Target
        Write-DWInstallEvent "Verified game directory committed at '$Target'. Compatibility setup follows; this is not yet the final success result."
    }
    finally {
        if (Test-Path -LiteralPath $stage) {
            Remove-Item -LiteralPath $stage -Recurse -Force
        }
    }
}

function Get-StatePaths {
    param([Parameter(Mandatory = $true)][string]$GameRoot)
    $stateRoot = Join-Path $GameRoot '.dw-modernizer'
    return [pscustomobject]@{
        Root = $stateRoot
        Backups = Join-Path $stateRoot 'backups'
        Manifest = Join-Path $stateRoot 'state.json'
    }
}

function Read-State {
    param([Parameter(Mandatory = $true)][string]$GameRoot)
    $paths = Get-StatePaths $GameRoot
    if (-not (Test-Path -LiteralPath $paths.Manifest -PathType Leaf)) { return $null }
    return Get-Content -LiteralPath $paths.Manifest -Raw | ConvertFrom-Json
}

function Assert-MaintenanceState([string]$GameRoot,$State) {
    $paths = Get-StatePaths $GameRoot
    if ($State.Destination -ne $GameRoot -or $State.SchemaVersion -ne 1) { throw 'Installation record does not match this folder.' }
    $seen = @{}
    $required = @()
    foreach ($record in $State.ManagedFiles) {
        $name = [string]$record.Name
        if ($name -notin $script:ManagedNames -or $seen.ContainsKey($name) -or $record.InstalledHash -notmatch '^[a-f0-9]{64}$') {
            throw "Unexpected managed file record: $name"
        }
        $seen[$name] = $true
        $target = Join-Path $GameRoot $name
        if ((Test-Path -LiteralPath $target) -and ((Get-Item -LiteralPath $target -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Unexpected redirection at $target"
        }
        if ($record.BackupName) {
            if ($record.BackupName -ne "$name.original") { throw "Unexpected backup for $name" }
            $required += $record.BackupName
        }
    }
    if ($State.DesktopShortcut -and $State.DesktopShortcut -ne (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Dominion Wars.lnk')) {
        throw 'The recorded shortcut is not on the current desktop. Check the original installation account and desktop location.'
    }
    if ($State.PSObject.Properties['DesktopShortcutBackupName'] -and $State.DesktopShortcutBackupName) {
        if (!$State.DesktopShortcut) { throw 'No shortcut destination for recorded backup.' }
        if ($State.DesktopShortcutBackupName -ne 'DesktopShortcut.original.lnk') { throw 'Unexpected shortcut backup.' }
        $required += $State.DesktopShortcutBackupName
    }
    foreach ($path in @($paths.Root,$paths.Backups,$paths.Manifest)) {
        if ((Test-Path -LiteralPath $path) -and ((Get-Item -LiteralPath $path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Unexpected redirection at $path"
        }
    }
    foreach ($name in $required) {
        $backup = Join-Path $paths.Backups $name
        if (![IO.File]::Exists($backup) -or ([IO.File]::GetAttributes($backup) -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Missing or redirected original backup: $backup. Maintenance stopped."
        }
        $null = Get-Sha256 $backup
    }
}

function Write-State {
    param(
        [Parameter(Mandatory = $true)][string]$GameRoot,
        [Parameter(Mandatory = $true)]$State
    )
    $paths = Get-StatePaths $GameRoot
    New-Item -ItemType Directory -Path $paths.Root -Force | Out-Null
    $temporary = "$($paths.Manifest).new"
    $State | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $temporary -Encoding UTF8
    Move-Item -LiteralPath $temporary -Destination $paths.Manifest -Force
}

function Copy-GameTreeTransactional {
    param(
        [Parameter(Mandatory = $true)][string]$Source,
        [Parameter(Mandatory = $true)][string]$Target
    )
    if (Test-Path -LiteralPath $Target) {
        throw "Destination already exists: '$Target'. Use that directory as SourcePath for an in-place install."
    }

    $parent = Split-Path -Parent $Target
    if (-not $parent) { throw "Destination must have a parent directory." }
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    $stage = Join-Path $parent ('.dw-stage-' + [guid]::NewGuid().ToString('N'))
    try {
        New-Item -ItemType Directory -Path $stage | Out-Null
        Copy-DWInstallTree -Source $Source -Destination $stage -Label 'Copying verified installed game'
        Assert-CompleteGameTree $stage
        Move-Item -LiteralPath $stage -Destination $Target
    }
    finally {
        if (Test-Path -LiteralPath $stage) {
            Remove-Item -LiteralPath $stage -Recurse -Force
        }
    }
}

function Update-IntroArtwork([string]$GameRoot,[switch]$Remove) {
    $tool=Join-Path $PSScriptRoot 'Artwork.exe'
    $root=(Get-StatePaths $GameRoot).Root
    $cache=Join-Path $root 'intro'
    $names=@('.dw-title.png') + @(2,24,25,32,36,43,53,55,82,88,90,93 | ForEach-Object { '.dw-background-{0:000}.png' -f $_ })
    try {
        if(Test-Path -LiteralPath $cache){
            if([IO.File]::GetAttributes($cache) -band [IO.FileAttributes]::ReparsePoint){return}
            if(![IO.File]::Exists((Join-Path $cache 'generated.json'))){return}
            $known=Get-Content -LiteralPath (Join-Path $cache 'generated.json') -Raw | ConvertFrom-Json
            $complete=$true
            foreach($name in $names){
                $file=Join-Path $cache $name
                if(![IO.File]::Exists($file)){ $complete=$false; continue }
                if((Get-Sha256 $file) -ne $known.$name){continue}
                if($Remove){[IO.File]::Delete($file)}
            }
            if($Remove){
                foreach($name in 'generated.json','previous.txt'){[IO.File]::Delete((Join-Path $cache $name))}
                [IO.Directory]::Delete($cache,$false)
                return
            }
            if($complete){return}
        }
        if($Remove -or ![IO.File]::Exists($tool)){return}
        $stage=Join-Path $root ('intro-'+[guid]::NewGuid().ToString('N'))
        $null=[IO.Directory]::CreateDirectory($stage)
        Write-DWInstallEvent 'Preparing launcher artwork from the opening movie. This may take a few minutes.'
        $proc=Start-Process -FilePath $tool -WorkingDirectory $PSScriptRoot -ArgumentList ('"'+$GameRoot+'" "'+$stage+'"') -WindowStyle Hidden -PassThru
        while(!$proc.WaitForExit(5000)){
            $count=[IO.Directory]::GetFiles($stage,'.dw-background-*.png').Length
            Write-DWInstallEvent "Preparing launcher artwork: $count of 12 scenes."
        }
        if($proc.ExitCode){throw 'Could not decode the original movie or title.'}
        $hashes=@{}
        foreach($name in $names){ $hashes[$name]=Get-Sha256 (Join-Path $stage $name) }
        [IO.File]::WriteAllText((Join-Path $stage 'generated.json'),($hashes | ConvertTo-Json))
        if([IO.Directory]::Exists($cache)){
            foreach($name in $names){
                $file=Join-Path $cache $name
                if(![IO.File]::Exists($file)){[IO.File]::Move((Join-Path $stage $name),$file)}
            }
        }else{ [IO.Directory]::Move($stage,$cache) }
    }catch{Write-DWInstallEvent "Optional artwork: $($_.Exception.Message)"}
    finally{
        if((Get-Variable stage -Scope Local -ErrorAction SilentlyContinue) -and [IO.Directory]::Exists($stage)){
            foreach($name in ($names+'generated.json')){[IO.File]::Delete((Join-Path $stage $name))}
            [IO.Directory]::Delete($stage,$false)
        }
    }
}

function Install-ManagedFiles {
    param([Parameter(Mandatory = $true)][string]$GameRoot)
    $oldState = Read-State $GameRoot
    if ($oldState) { Assert-MaintenanceState $GameRoot $oldState }

    # Preflight the entire payload before replacing any installed file.
    foreach ($name in $script:ManagedNames) {
        if (-not (Test-Path -LiteralPath (Join-Path $script:PayloadRoot $name) -PathType Leaf)) {
            throw "Modernizer payload is incomplete: '$name' is missing."
        }
    }
    Assert-FileHash -Path (Join-Path $script:PayloadRoot 'ddraw.dll') `
        -Expected $script:DDrawCompatHash -Description 'Bundled DDrawCompat 0.7.1'
    Assert-FileHash -Path (Join-Path $script:PayloadRoot 'DDrawCompat-Focus.dll') `
        -Expected $script:FocusWrapperHash -Description 'Optional DDrawCompat focus build'
    foreach ($name in $script:ManagedNames) {
        $target = Join-Path $GameRoot $name
        if (Test-Path -LiteralPath $target -PathType Leaf) {
            try {
                $handle = [IO.File]::Open($target, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
                $handle.Dispose()
            }
            catch { throw "Cannot replace '$name'; it may be locked or read-only. No managed files have been changed. $($_.Exception.Message)" }
        }
    }

    Import-Module (Join-Path $script:PayloadRoot 'DominionWarsFocus.psm1') -Force
    $focusRecovery = Restore-DominionWarsFocusSession -GameRoot $GameRoot -AllowConflicts
    if ($focusRecovery -and $focusRecovery.PreservedChanges) { Write-Warning 'Repair/install is replacing changed compatibility files; interrupted focus backups remain in .dw-launcher\focus-backups.' }
    $paths = Get-StatePaths $GameRoot
    New-Item -ItemType Directory -Path $paths.Backups -Force | Out-Null
    $records = @()

    foreach ($name in $script:ManagedNames) {
        $source = Join-Path $script:PayloadRoot $name
        if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
            throw "Modernizer payload is incomplete: '$name' is missing."
        }
        $target = Join-Path $GameRoot $name
        $backupName = $null

        $oldRecord = $null
        if ($oldState) {
            $oldRecord = @($oldState.ManagedFiles | Where-Object { $_.Name -eq $name }) | Select-Object -First 1
        }

        if ($oldRecord) {
            if ($oldRecord.BackupName) {
                $backupName = [string]$oldRecord.BackupName
            }
            if ([IO.File]::Exists($target)) {
                $current = Get-Sha256 $target
                if ($current -ne $oldRecord.InstalledHash -and $current -ne (Get-Sha256 $source)) {
                    Save-ModifiedFile $target $current
                }
            }
        }
        elseif (Test-Path -LiteralPath $target -PathType Leaf) {
            $backupName = $name + '.original'
            $backupPath = Join-Path $paths.Backups $backupName
            if (-not (Test-Path -LiteralPath $backupPath)) {
                Copy-Item -LiteralPath $target -Destination $backupPath
            }
            if ((Get-Sha256 $backupPath) -ne (Get-Sha256 $target)) { throw "Conflicting original backup: $backupPath" }
        }

        Copy-Item -LiteralPath $source -Destination $target -Force
        $records += [pscustomobject]@{
            Name = $name
            InstalledHash = Get-Sha256 $target
            BackupName = $backupName
        }
    }

    return $records
}

function Save-ModifiedFile([string]$Target,[string]$ExpectedHash) {
    $saved = $Target + '.user-' + [guid]::NewGuid().ToString('N')
    [IO.File]::Copy($Target,$saved)
    if ((Get-Sha256 $saved) -ne $ExpectedHash) { throw "Could not preserve changes to $Target" }
    Write-Warning "Modified file preserved at $saved"
}

function Test-OwnedDesktopShortcut {
    param([string]$Path, [string]$GameRoot, $State)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $false }
    if ($State -and $State.PSObject.Properties.Name -contains 'DesktopShortcutHash' -and $State.DesktopShortcutHash) {
        return (Get-Sha256 $Path) -eq $State.DesktopShortcutHash
    }
    # Legacy schema has no recorded shortcut hash. Check its actual target.
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($Path)
    return $shortcut.TargetPath -eq (Join-Path $GameRoot 'Play Dominion Wars.cmd') -and
        $shortcut.WorkingDirectory -eq $GameRoot -and -not $shortcut.Arguments
}

function Install-DesktopShortcut {
    param([Parameter(Mandatory = $true)][string]$GameRoot,
        [string]$DesktopDirectory = [Environment]::GetFolderPath('Desktop'))

    $shortcutPath = Join-Path $DesktopDirectory 'Dominion Wars.lnk'
    $oldState = Read-State $GameRoot
    $backupName = $null
    if ($oldState -and $oldState.PSObject.Properties.Name -contains 'DesktopShortcutBackupName') {
        $backupName = $oldState.DesktopShortcutBackupName
    }
    if (Test-Path -LiteralPath $shortcutPath -PathType Leaf) {
        if ($oldState -and $oldState.DesktopShortcut -eq $shortcutPath) {
            if (-not (Test-OwnedDesktopShortcut -Path $shortcutPath -GameRoot $GameRoot -State $oldState)) {
                throw 'The desktop shortcut changed since installation. Refusing to replace it; use -NoDesktopShortcut or retain your modified shortcut.'
            }
        }
        else {
            $paths = Get-StatePaths $GameRoot
            $backupName = 'DesktopShortcut.original.lnk'
            New-Item -ItemType Directory -Path $paths.Backups -Force | Out-Null
            $backupPath = Join-Path $paths.Backups $backupName
            if (Test-Path -LiteralPath $backupPath) {
                if ((Get-Sha256 $backupPath) -ne (Get-Sha256 $shortcutPath)) { throw 'An earlier desktop shortcut backup exists. Refusing to overwrite it.' }
            }
            else { Copy-Item -LiteralPath $shortcutPath -Destination $backupPath }
        }
    }
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($shortcutPath)
    $shortcut.TargetPath = if ($script:HasHost) { Join-Path $GameRoot 'WindowHost.exe' } else { Join-Path $GameRoot 'Play Dominion Wars.cmd' }
    $shortcut.Arguments = ''
    $shortcut.WindowStyle = 1
    $shortcut.WorkingDirectory = $GameRoot
    $icon = Join-Path $GameRoot 'ds9dw.exe'
    $shortcut.IconLocation = "$icon,0"
    $shortcut.Description = 'Launch Dominion Wars with modern Windows compatibility fixes'
    $shortcut.Save()
    return [pscustomobject]@{ Path = $shortcutPath; Hash = Get-Sha256 $shortcutPath; BackupName = $backupName }
}

function Remove-DesktopShortcut {
    param([string]$GameRoot, $State)
    if (-not $State.DesktopShortcut) { return }
    $path = [string]$State.DesktopShortcut
    $paths = Get-StatePaths $GameRoot
    $backup = $null
    if ($State.PSObject.Properties.Name -contains 'DesktopShortcutBackupName' -and $State.DesktopShortcutBackupName) {
        if ($State.DesktopShortcutBackupName -ne 'DesktopShortcut.original.lnk') { throw 'Unrecognized desktop shortcut backup name.' }
        $backup = Join-Path $paths.Backups $State.DesktopShortcutBackupName
    }
    if (-not (Test-Path -LiteralPath $path) -or (Test-OwnedDesktopShortcut -Path $path -GameRoot $GameRoot -State $State)) {
        if ($backup -and (Test-Path -LiteralPath $backup -PathType Leaf)) { Copy-Item -LiteralPath $backup -Destination $path -Force }
        elseif (Test-Path -LiteralPath $path -PathType Leaf) { Remove-Item -LiteralPath $path }
    }
    else {
        Write-Warning 'Keeping the modified desktop shortcut.'
        if ($backup -and (Test-Path -LiteralPath $backup -PathType Leaf)) {
            $recovered = Join-Path (Split-Path -Parent $path) ('Dominion Wars (before modernizer - ' + [guid]::NewGuid().ToString('N').Substring(0, 8) + ').lnk')
            Copy-Item -LiteralPath $backup -Destination $recovered
            Write-Warning "Original shortcut preserved separately: $recovered"
        }
    }
}

function Show-Status {
    param([Parameter(Mandatory = $true)][string]$GameRoot)

    if (-not (Test-Path -LiteralPath $GameRoot -PathType Container)) {
        [pscustomobject]@{ Destination = $GameRoot; GameVersion = 'not installed'; Modernizer = 'not installed' }
        return
    }

    try { $game = Get-GameVersion $GameRoot } catch { $game = [pscustomobject]@{ Version = 'not detected'; Hash = $null } }
    $state = Read-State $GameRoot
    $managedStatus = if ($state) { 'installed ' + $state.ModernizerVersion } else { 'not installed' }
    [pscustomobject]@{
        Destination = $GameRoot
        GameVersion = $game.Version
        ExecutableHash = $game.Hash
        Modernizer = $managedStatus
    }
}

if ($Action -eq 'CheckMedia') {
    Assert-RetailMedia (Get-NormalizedPath $MediaPath) -Quick
    try { Assert-FileHash -Path $PatchPath -Expected $script:PatchHash -Description 'Official 1.04 patch' }
    catch { throw "Official 1.04 patch verification failed: $($_.Exception.Message)" }
    return
}
if ($Action -eq 'CheckPatch') {
    Assert-FileHash -Path $PatchPath -Expected $script:PatchHash -Description 'Official 1.04 patch'
    return
}
if ($Action -eq 'Discover') {
    $detectedPatch = Resolve-OfficialPatchPath $null
    [pscustomobject]@{ Media=Find-RetailMedia; Patch=$detectedPatch }
    return
}
$operationSucceeded = $false
$registrationFailed = $false
$committed = $false
$installerConsoleGuard = $null
$sessionLock = $null
$locked = $false
try {
if ($Action -ne 'Status' -and !$WhatIfPreference) {
    $sessionLock=[Threading.Mutex]::new($false,'Local\DominionWarsModernizer.Display')
    try { $locked=$sessionLock.WaitOne(0) } catch [Threading.AbandonedMutexException] { $locked=$true }
    if (!$locked) { throw 'Close Dominion Wars and its launcher before maintenance.' }
}
if ($CompletionMarker -and (Test-Path -LiteralPath $CompletionMarker)) {
    throw 'Completion marker already exists. Refusing to reuse it.'
}
if ($Action -ne 'Status' -and -not $WhatIfPreference) {
    $installerConsoleGuard = Start-DWInstallConsoleGuard
    $null = Start-DWInstallLog -Action $Action -Root $LogDirectory
    Write-DWInstallEvent "Modernizer $script:ProductVersion (installer revision console-guard-2); Windows $([Environment]::OSVersion.VersionString); PowerShell $($PSVersionTable.PSVersion)."
    Write-DWInstallEvent $installerConsoleGuard.Status
    Write-DWInstallEvent 'Disc verification and copying can take several minutes. Do not press Ctrl+C to advance a slow operation; it requests cancellation.'
}
$destinationPath = Get-NormalizedPath $Destination
if ($Action -ne 'Status') { Assert-GameNotRunning -GameRoot $destinationPath }

switch ($Action) {
    'Status' {
        Show-Status $destinationPath
    }

    'Install' {
        Write-DWInstallEvent 'Locating installation source and mounted retail media.'
        if (-not $SourcePath -and -not $MediaPath) {
            $MediaPath = Find-RetailMedia
            if ($MediaPath) {
                Write-DWInstallEvent "Detected Dominion Wars retail media at '$MediaPath'."
            }
        }
        if ([bool]$SourcePath -eq [bool]$MediaPath) {
            throw 'Install requires one source: a verified -SourcePath or mounted original -MediaPath. No retail media was auto-detected.'
        }

        if ($MediaPath) {
            $media = Get-NormalizedPath $MediaPath
            Write-DWInstallEvent 'Locating the owner-supplied official 1.04 patch. If a file-selection dialog opens, choose ds9dw1to4.exe.'
            $patch = Resolve-OfficialPatchPath $PatchPath
            Assert-FileHash -Path $patch -Expected $script:PatchHash -Description 'Official 1.04 patch'
            $extractor = Resolve-CabExtractorPath $CabExtractorPath
            if ($PSCmdlet.ShouldProcess($destinationPath, "Reconstruct and patch Dominion Wars from '$media'")) {
                New-GameTreeFromMedia -MediaRoot $media -Patch $patch `
                    -Extractor $extractor -Target $destinationPath
            }
        }
        else {
            $source = Get-NormalizedPath $SourcePath
            Assert-CompleteGameTree $source
            $sourceGame = Get-GameVersion $source
            if ($sourceGame.Version -eq '1.01') {
                throw 'A 1.01 installed tree is not yet accepted directly; use -MediaPath or update it to 1.04 first.'
            }
            if ($sourceGame.Version -ne '1.04') {
                throw "Unrecognized ds9dw.exe (SHA-256 $($sourceGame.Hash)). Refusing to overwrite it."
            }

            if ($source -ne $destinationPath) {
                if ($PSCmdlet.ShouldProcess($destinationPath, "Copy verified Dominion Wars 1.04 from '$source'")) {
                    Copy-GameTreeTransactional -Source $source -Target $destinationPath
                }
            }
        }

        if ($WhatIfPreference) { return }

        Assert-CompleteGameTree $destinationPath
        if ($PSCmdlet.ShouldProcess($destinationPath, 'Install Dominion Wars modern compatibility files')) {
            $previousState = Read-State $destinationPath
            if (-not $NoDesktopShortcut -and $previousState -and $previousState.DesktopShortcut -and
                (Test-Path -LiteralPath $previousState.DesktopShortcut -PathType Leaf) -and
                -not (Test-OwnedDesktopShortcut -Path $previousState.DesktopShortcut -GameRoot $destinationPath -State $previousState)) {
                throw 'The existing desktop shortcut was modified. Use -NoDesktopShortcut to preserve it during installation.'
            }
            Write-DWInstallEvent 'Installing and verifying compatibility files.'
            $records = Install-ManagedFiles $destinationPath
            $shortcutPath = $null
            $shortcutHash = $null; $shortcutBackup = $null
            if (-not $NoDesktopShortcut) {
                Write-DWInstallEvent 'Creating the desktop launcher shortcut.'
                $shortcut = Install-DesktopShortcut $destinationPath
                $shortcutPath = $shortcut.Path; $shortcutHash = $shortcut.Hash; $shortcutBackup = $shortcut.BackupName
            }
            elseif ($previousState) {
                $shortcutPath = $previousState.DesktopShortcut
                if ($previousState.PSObject.Properties.Name -contains 'DesktopShortcutHash') { $shortcutHash = $previousState.DesktopShortcutHash }
                if ($previousState.PSObject.Properties.Name -contains 'DesktopShortcutBackupName') { $shortcutBackup = $previousState.DesktopShortcutBackupName }
            }
            $state = [ordered]@{
                SchemaVersion = 1
                ModernizerVersion = $script:ProductVersion
                InstalledUtc = [DateTime]::UtcNow.ToString('o')
                GameVersion = '1.04'
                GameExecutableHash = $script:Exe104Hash
                Destination = $destinationPath
                DesktopShortcut = $shortcutPath
                DesktopShortcutHash = $shortcutHash
                DesktopShortcutBackupName = $shortcutBackup
                ManagedFiles = $records
            }
            Write-State -GameRoot $destinationPath -State $state
            $committed = $true
        }
        Show-Status $destinationPath
    }

    'Repair' {
        Assert-CompleteGameTree $destinationPath
        $game = Get-GameVersion $destinationPath
        if ($game.Version -ne '1.04') {
            throw "Repair requires the verified 1.04 executable; found $($game.Version) ($($game.Hash))."
        }
        if (-not (Read-State $destinationPath)) { throw 'The modernizer is not installed in this directory.' }
        if ($PSCmdlet.ShouldProcess($destinationPath, 'Repair Dominion Wars modern compatibility files')) {
            $records = Install-ManagedFiles $destinationPath
            $state = Read-State $destinationPath
            $state.ManagedFiles = $records
            $state.ModernizerVersion = $script:ProductVersion
            if ($state.DesktopShortcut -and -not $NoDesktopShortcut) {
                if (-not (Test-Path -LiteralPath $state.DesktopShortcut) -or
                    (Test-OwnedDesktopShortcut -Path $state.DesktopShortcut -GameRoot $destinationPath -State $state)) {
                    $shortcut = Install-DesktopShortcut -GameRoot $destinationPath -DesktopDirectory (Split-Path -Parent $state.DesktopShortcut)
                    $state | Add-Member -NotePropertyName DesktopShortcutHash -NotePropertyValue $shortcut.Hash -Force
                    $state | Add-Member -NotePropertyName DesktopShortcutBackupName -NotePropertyValue $shortcut.BackupName -Force
                }
                else { Write-Warning 'Keeping the modified desktop shortcut during repair.' }
            }
            $state | Add-Member -NotePropertyName RepairedUtc `
                -NotePropertyValue ([DateTime]::UtcNow.ToString('o')) -Force
            Write-State -GameRoot $destinationPath -State $state
            $committed = $true
        }
        Show-Status $destinationPath
    }

    'Uninstall' {
        $state = Read-State $destinationPath
        if (-not $state) { throw 'The modernizer is not installed in this directory.' }
        $paths = Get-StatePaths $destinationPath
        if ($PSCmdlet.ShouldProcess($destinationPath, 'Remove the modernizer and restore replaced files')) {
            Assert-MaintenanceState $destinationPath $state
            Import-Module (Join-Path $script:PayloadRoot 'DominionWarsFocus.psm1') -Force
            $null = Restore-DominionWarsFocusSession -GameRoot $destinationPath -AllowConflicts
            if ([IO.File]::Exists((Join-Path $destinationPath '.dw-native\.managed-native.json'))) {
                . (Join-Path $script:PayloadRoot 'NativeRuntime.ps1')
                Remove-NativeRuntime $destinationPath
            }
            foreach ($record in $state.ManagedFiles) {
                $target = Join-Path $destinationPath ([string]$record.Name)
                $backup = if ($record.BackupName) { Join-Path $paths.Backups ([string]$record.BackupName) } else { $null }
                if ($backup) {
                    $originalHash = Get-Sha256 $backup
                    if ([IO.File]::Exists($target)) {
                        $currentHash = Get-Sha256 $target
                        if ($currentHash -eq $originalHash) { continue }
                        if ($currentHash -ne $record.InstalledHash) {
                            Save-ModifiedFile $target $currentHash
                        }
                    }
                    Copy-Item -LiteralPath $backup -Destination $target -Force
                    if ((Get-Sha256 $target) -ne $originalHash) { throw "Restore failed: $target" }
                }
                elseif (Test-Path -LiteralPath $target -PathType Leaf) {
                    $currentHash = Get-Sha256 $target
                    if ($currentHash -eq [string]$record.InstalledHash) {
                        Remove-Item -LiteralPath $target -Force
                    }
                    else {
                        Write-Warning "Keeping modified managed file: $target"
                    }
                }
            }
            Remove-DesktopShortcut -GameRoot $destinationPath -State $state
            Update-IntroArtwork $destinationPath -Remove
            try {
                . (Join-Path $PSScriptRoot 'SetupRegistration.ps1')
                Unregister-DWSetup $destinationPath
            } catch { throw "Removal incomplete. Windows Apps registration could not be removed. Installation record retained for retry: $_" }
            [IO.File]::Delete((Join-Path $paths.Root 'DominionWarsSetup.exe'))
            [IO.File]::Delete($paths.Manifest)
            $consumed = @($state.ManagedFiles | Where-Object BackupName | ForEach-Object BackupName)
            if ($state.PSObject.Properties['DesktopShortcutBackupName'] -and $state.DesktopShortcutBackupName) {
                $consumed += $state.DesktopShortcutBackupName
            }
            foreach ($name in $consumed) {
                try { [IO.File]::Delete((Join-Path $paths.Backups $name)) } catch { Write-Warning "Backup retained: $name" }
            }
            foreach ($dir in $paths.Backups,$paths.Root) {
                if ([IO.Directory]::Exists($dir)) {
                    try { [IO.Directory]::Delete($dir,$false) } catch { Write-Warning "Additional files retained in $dir" }
                }
            }
        }
        Show-Status $destinationPath
    }
}

if ($committed -and $Action -in 'Install','Repair') { Update-IntroArtwork $destinationPath }
if ($MaintenanceSetup -and $Action -in 'Install','Repair' -and -not $WhatIfPreference) {
    if (-not $committed) { throw 'No committed installation for Windows Apps registration.' }
    Write-DWInstallEvent "$Action core files committed. Windows Apps registration pending."
    try {
        . (Join-Path $PSScriptRoot 'SetupRegistration.ps1')
        Register-DWSetup $destinationPath $MaintenanceSetup
    } catch {
        $registrationFailed = $true
        $cause = $_.Exception.GetBaseException()
        $reason = $cause.Message -replace '[\r\n]+',' '
        Write-DWInstallEvent ("Windows Apps registration FAILED: {0} (HRESULT 0x{1:X8}) {2}" -f $reason,$cause.HResult,$_.ScriptStackTrace)
    }
    if (-not $registrationFailed) { Write-DWInstallEvent 'Windows Apps registration completed.' }
    [pscustomobject]@{ MaintenanceRegistered = (-not $registrationFailed); LogPath = Get-DWInstallLogPath }
}
if ($CompletionMarker -and $Action -eq 'Install' -and -not $WhatIfPreference -and -not $registrationFailed) {
    $markerStream = [IO.File]::Open($CompletionMarker, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
    try {
        $markerBytes = [Text.Encoding]::UTF8.GetBytes('Dominion Wars installation completed successfully.' + [Environment]::NewLine)
        $markerStream.Write($markerBytes, 0, $markerBytes.Length)
    }
    finally { $markerStream.Dispose() }
}
$operationSucceeded = -not $registrationFailed
}
catch {
    if (Get-DWInstallLogPath) {
        Write-DWInstallEvent "FAILED: $($_.Exception.GetBaseException().Message)"
        Write-DWInstallEvent "Location: $($_.ScriptStackTrace)"
    }
    throw
}
finally {
    try {
        if (Get-DWInstallLogPath) {
            $result = if ($operationSucceeded) { 'completed successfully' } else { 'did not complete (failure or cancellation); do not treat this as a successful installation' }
            if ($registrationFailed) { $result = 'PARTIAL: core files committed; Windows Apps registration failed. Repair and removal through Settings may be unavailable' }
            Write-DWInstallEvent "$Action $result. Log retained at $(Get-DWInstallLogPath)"
        }
    }
    finally {
        if ($locked) { $sessionLock.ReleaseMutex() }
        if ($sessionLock) { $sessionLock.Dispose() }
        Stop-DWInstallConsoleGuard -Guard $installerConsoleGuard
    }
}
