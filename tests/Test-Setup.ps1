param([Parameter(Mandatory=$true)][string]$VerifiedGame,[string]$SetupExe)
$ErrorActionPreference='Stop'
$root = Split-Path -Parent $PSScriptRoot
$fixture = Join-Path $root ('.test-setup-' + [guid]::NewGuid().ToString('N'))
$gameRoot = Join-Path $fixture 'Game with spaces'
$env:LOCALAPPDATA = Join-Path $fixture 'Local'
New-Item -ItemType Directory -Path $gameRoot,$env:LOCALAPPDATA | Out-Null
Copy-Item -LiteralPath (Join-Path $VerifiedGame 'ds9dw.exe') -Destination $gameRoot
foreach ($name in 'binkw32.dll','rs\Bolts\ds9blt.blt','rs\Bolts\ds9dat.blt','rs\Bolts\ds9media.blt','rs\Missions\shipcapt.mis','rs\Video\IntroDS9.bik','example.sav') {
    New-Item -ItemType File -Path (Join-Path $gameRoot $name) -Force | Out-Null
}
. (Join-Path $root 'installer\Setup.ps1') -Destination $gameRoot -SetupExe $SetupExe
$form.ShowInTaskbar=$false
$form.Opacity=0
$form.Show()
function Assert-Setup($Condition,$Label) {
    if (-not $Condition) { throw "Failed $Label. $($result.Text) $($details.Text)" }
    Write-Host "PASS $Label"
}
function Wait-SetupTest {
    if (-not $wizard.Pending.AsyncWaitHandle.WaitOne(20000)) { throw 'Worker timeout' }
    if ($wizard.Page -eq 'Progress') { Update-SetupProgress }
    Complete-SetupWork
}
function Invoke-SetupTest {
    if ($wizard.Page -eq 'Maintenance') { $next.PerformClick() }
    Assert-Setup ($wizard.Page -eq 'Review') 'review before changes'
    $next.PerformClick()
    $deadline = [DateTime]::UtcNow.AddSeconds(25)
    while ($wizard.Worker -and [DateTime]::UtcNow -lt $deadline) {
        [System.Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 20
    }
    Assert-Setup ($wizard.Page -eq 'Result') 'timer completed'
    Assert-Setup $wizard.Success $wizard.Operation
}
Show-SetupMedia
Wait-SetupTest
Start-SetupWork CheckPatch @{PatchPath=(Join-Path $gameRoot 'example.sav')}
Wait-SetupTest
Assert-Setup ($mediaNote.Text -match 'full North American') 'bad patch gives retry guidance'
Show-SetupFolder
$next.PerformClick()
Assert-Setup ($wizard.Page -eq 'Review' -and $shortcut.Checked) 'in-place setup recognizes existing game'
$shortcut.Checked=$false
Invoke-SetupTest
if ($SetupExe) {
    . (Join-Path $root 'installer\SetupRegistration.ps1')
    $name = Get-DWSetupKey $gameRoot
    $cache = Join-Path $gameRoot '.dw-modernizer\DominionWarsSetup.exe'
    $entry = Get-ItemProperty -LiteralPath "HKCU:\$name"
    Assert-Setup ($entry.UninstallString -eq ('"'+$cache+'" /remove') -and [IO.File]::Exists($cache)) 'Windows Apps registration'
    $probe = Start-Process -FilePath $cache -ArgumentList '/verify' -WindowStyle Hidden -Wait -PassThru
    Assert-Setup ($probe.ExitCode -eq 0) 'installed maintenance executable starts independently'
}
$launch = Join-Path $gameRoot 'Launch-DominionWars.ps1'
& $launch -DiagnoseOnly
$pref = Join-Path $gameRoot '.dw-launcher\settings.json'
[IO.File]::WriteAllText($pref,'{"Schema":1,"Graphics":"Native","Focus":"Baseline","Visual":"Sharper","Refresh":60}')
Open-SetupDestination
Assert-Setup ($wizard.Page -eq 'Maintenance' -and $repair.Checked) 'repair by default'
Invoke-SetupTest
& $launch -DiagnoseOnly
$report = Get-Content -LiteralPath (Join-Path $gameRoot '.dw-launcher\diagnostics.json') -Raw | ConvertFrom-Json
Assert-Setup ($report.FocusModeRequested -eq 'Baseline' -and $report.VisualPresetRequested -eq 'Sharper' -and $report.PreferredRefreshRate -eq 60 -and $report.GraphicsBackendRequested -eq 'Native') 'preferences survive repair'
[IO.File]::WriteAllText($pref,'{"Schema":99}')
& $launch -DiagnoseOnly
$report = Get-Content -LiteralPath (Join-Path $gameRoot '.dw-launcher\diagnostics.json') -Raw | ConvertFrom-Json
Assert-Setup ($report.FocusModeRequested -eq 'Auto' -and $report.VisualPresetRequested -eq 'Baseline' -and $report.PreferredRefreshRate -eq 0) 'recommended settings restored'
Open-SetupDestination
$remove.Checked=$true
Invoke-SetupTest
Assert-Setup ((Test-Path -LiteralPath (Join-Path $gameRoot 'example.sav')) -and (Test-Path -LiteralPath (Join-Path $gameRoot 'ds9dw.exe')) -and -not (Test-Path -LiteralPath $launch)) 'removal keeps game and save'
if ($SetupExe) { Assert-Setup (-not (Test-Path -LiteralPath "HKCU:\$name")) 'registration removed' }
$form.Dispose()
$timer.Dispose()
