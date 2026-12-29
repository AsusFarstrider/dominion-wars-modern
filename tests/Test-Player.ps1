param([string]$InstalledGame)
$ErrorActionPreference='Stop'
$project=Split-Path $PSScriptRoot -Parent
if (!$InstalledGame) { $InstalledGame=Join-Path $project 'src\payload' }
. (Join-Path $InstalledGame 'Launcher.ps1') -ShowLauncher
$scratch=Join-Path $project ('.test-player-'+[guid]::NewGuid().ToString('N'))
$settingsFile=Join-Path $scratch 'settings.json'
$form.Opacity=0
$form.ShowInTaskbar=$false
$form.Show()
function Check($test,$name) { if(!$test){throw $name}; Write-Host "PASS $name" }
try {
    $panel.Opacity=0
    $panel.Show()
    $defaults.PerformClick()
    Check ($modes[0].Checked -and $focus.Checked -and !$skip.Checked) 'Classic defaults'
    $bmp=[Drawing.Bitmap]::new($form.Width,$form.Height)
    $form.DrawToBitmap($bmp,[Drawing.Rectangle]::new(0,0,$form.Width,$form.Height))
    $bmp.Save((Join-Path $project '.test-launcher-ui.png'))
    $bmp.Dispose()
    $panelBmp=[Drawing.Bitmap]::new($panel.Width,$panel.Height)
    $panel.DrawToBitmap($panelBmp,[Drawing.Rectangle]::new(0,0,$panel.Width,$panel.Height))
    $panelBmp.Save((Join-Path $project '.test-settings-ui.png'))
    $panelBmp.Dispose()
    $modes[1].PerformClick()
    Check (!$modes[1].Enabled -and !$modes[1].TabStop -and !$visual.Enabled -and $modes[0].Checked) 'Enhanced cannot be selected'
    $old=New-PlayerSettings
    $old.RenderMode='Enhanced'
    $old.Visual='Enhanced3D'
    $old.SkipLauncher=$true
    Save-PlayerSettings $settingsFile $old
    Set-Choices (Read-PlayerSettings $settingsFile)
    Check (!$skip.Checked -and $modes[0].Checked -and $status.Text -match 'disabled') 'Saved Enhanced cannot auto-launch'
    $refused=$false
    try { Get-PlayerCommand $old $false } catch { $refused=$true }
    Check $refused 'Enhanced command refused'
    [IO.File]::WriteAllText($settingsFile,'{"Schema":1,"Graphics":"Auto","Visual":"Sharper","Refresh":0,"Focus":"Auto"}')
    Set-Choices (Read-PlayerSettings $settingsFile)
    Check ($modes[0].Checked -and (Get-Choices).Visual -eq 'Baseline') 'Legacy visual presets open Classic'
    $skip.Checked=$true
    $graphics.SelectedIndex=1
    $save.PerformClick()
    if(!$panel.Visible){$panel.Show()}
    $p=Read-PlayerSettings $settingsFile
    Check ($p.RenderMode -eq 'Classic' -and $p.SkipLauncher -and $focus.Enabled) 'Classic and skip persisted'
    $route=(Get-PlayerCommand $p $false) -join ' '
    Check ($route -eq 'Launch-DominionWars.ps1 -VisualPreset Baseline -FocusMode Auto -GraphicsBackend Native -RefreshRate 0') 'legacy backend routing'
    $modes[2].PerformClick()
    Check (((Get-PlayerCommand (Get-Choices) $false) -join ' ') -eq 'Launch-Native.ps1') 'Native distinct from backend'
    $defaults.PerformClick()
    $save.PerformClick()
    $p=Read-PlayerSettings $settingsFile
    Check (!$p.SkipLauncher -and $p.RenderMode -eq 'Classic' -and $p.Focus -eq 'Auto') 'restore defaults'
    [IO.File]::WriteAllText($settingsFile,'{"Schema":1,"Graphics":"Native","Visual":"Baseline","Refresh":60,"Focus":"Auto"}')
    Set-Choices (Read-PlayerSettings $settingsFile)
    Check ($modes[0].Checked -and $graphics.SelectedIndex -eq 1 -and $refresh.SelectedIndex -eq 1) '0.8 settings'
} finally { $panel.Dispose(); $info.Dispose(); $timer.Dispose(); $form.Dispose() }
