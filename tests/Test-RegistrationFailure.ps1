param([Parameter(Mandatory=$true)][string]$VerifiedGame)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$fixture = Join-Path $root ('.test-registration-' + [guid]::NewGuid().ToString('N'))
$game = Join-Path $fixture 'Game'
$env:LOCALAPPDATA = Join-Path $fixture 'Local'
New-Item -ItemType Directory -Path $game,$env:LOCALAPPDATA | Out-Null
Copy-Item -LiteralPath (Join-Path $VerifiedGame 'ds9dw.exe') -Destination $game
foreach ($file in 'binkw32.dll','rs\Bolts\ds9blt.blt','rs\Bolts\ds9dat.blt','rs\Bolts\ds9media.blt','rs\Missions\shipcapt.mis','rs\Video\IntroDS9.bik','example.sav') {
    New-Item -ItemType File -Path (Join-Path $game $file) -Force | Out-Null
}
$missing = Join-Path $fixture 'missing.exe'
$engine = Join-Path $root 'installer\DominionWarsModernizer.ps1'
$logs = Join-Path $fixture 'Logs'
$marker = Join-Path $fixture 'success.marker'
$cache = Join-Path $game '.dw-modernizer\DominionWarsSetup.exe'
foreach ($action in 'Install','Repair') {
    if ($action -eq 'Repair') { [IO.File]::WriteAllText($cache,'prior') }
    $outcome = & $engine -Action $action -SourcePath $game -Destination $game -NoDesktopShortcut -NonInteractive -LogDirectory $logs -MaintenanceSetup $missing -CompletionMarker $marker | Select-Object -Last 1
    $log = [IO.File]::ReadAllText($outcome.LogPath)
    if ($outcome.MaintenanceRegistered -ne $false -or $log -notmatch "$action PARTIAL:" -or
        $log -notmatch 'registration FAILED:.*missing.exe' -or $log -match 'completed successfully' -or
        (Test-Path -LiteralPath $marker) -or !(Test-Path -LiteralPath (Join-Path $game '.dw-modernizer\state.json'))) {
        throw "Invalid partial result for $action"
    }
    Write-Host "PASS $action partial, logged failure and no success marker"
}
if ([IO.File]::ReadAllText($cache) -ne 'prior' -or !(Test-Path -LiteralPath (Join-Path $game 'example.sav'))) { throw 'Prior cache or save changed' }
Write-Host 'PASS prior cache and save retained'
& $engine -Action Repair -Destination $game -NoDesktopShortcut -NonInteractive -LogDirectory $logs | Out-Null
if (!(Get-ChildItem $logs -Filter 'Repair-*.log' | Select-String 'Repair completed successfully')) { throw 'CLI regression' }
Write-Host 'PASS CLI repair without registration'

# Simulate a blocked verification read using inert text only.
& {
    . (Join-Path $root 'installer\SetupRegistration.ps1')
    $source = Join-Path $fixture 'inert.txt'
    [IO.File]::WriteAllText($source,'test input only')
    function Get-FileHash {
        [CmdletBinding()]param([string]$LiteralPath)
        if (!$LiteralPath.StartsWith($cache + '.')) { throw 'Unexpected verification path' }
        throw [IO.IOException]::new('Simulated blocked verification')
    }
    function Get-DWSetupKey { throw 'Registry must not be reached' }
    try { Register-DWSetup $game $source; throw 'Expected verification failure' }
    catch { if ($_.Exception.Message -ne 'Simulated blocked verification') { throw } }
    if ([IO.File]::ReadAllText($cache) -ne 'prior') { throw 'Previous cache changed' }
    Write-Host 'PASS blocked verification did not replace prior cache or reach registration'
}
& {
    . (Join-Path $root 'installer\SetupRegistration.ps1')
    function Set-DWSetupEntry { throw 'Simulated registration failure' }
    try { Register-DWSetup $game (Join-Path $fixture 'inert.txt'); throw 'Expected registration failure' }
    catch { if ($_.Exception.Message -ne 'Simulated registration failure') { throw } }
    if ([IO.File]::ReadAllText($cache) -ne 'prior') { throw 'Cache rollback failed' }
    if (Get-ChildItem (Split-Path $cache) | Where-Object Name -like 'DominionWarsSetup.exe.*') { throw 'Stale staged cache' }
    Write-Host 'PASS failure after promotion rolls back cache and clears temporary files'
}
