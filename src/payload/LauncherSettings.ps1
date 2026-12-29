# Schema 1 retains the 0.8 keys. RenderMode is independent of Graphics=Native.
function New-PlayerSettings {
    [pscustomobject]@{Schema=1; RenderMode='Classic'; Graphics='Auto'; Visual='Baseline'
        Focus='Auto'; Refresh=0; SkipLauncher=$false; EnhancedPreset='Enhanced3D'}
}
function Read-PlayerSettings([string]$Path) {
    if (![IO.File]::Exists($Path)) { return New-PlayerSettings }
    $p = [IO.File]::ReadAllText($Path) | ConvertFrom-Json -ErrorAction Stop
    if ($p -isnot [pscustomobject] -or $p.Schema -ne 1 -or
        $p.Graphics -notin 'Auto','Native','D3D9On12' -or $p.Visual -notin 'Baseline','Enhanced3D','Sharper','ResourceSaving' -or
        $p.Focus -notin 'Auto','Baseline' -or $p.Refresh -notin 0,60 -or
        $p.Graphics -isnot [string] -or $p.Visual -isnot [string] -or $p.Focus -isnot [string] -or
        ($p.Refresh -isnot [int] -and $p.Refresh -isnot [long])) { throw 'Unsupported or incomplete preferences.' }
    $defaults = New-PlayerSettings
    if ($p.Visual -ne 'Baseline') {
        $defaults.RenderMode='Enhanced'
        $defaults.EnhancedPreset=$p.Visual
    }
    foreach ($key in 'RenderMode','EnhancedPreset','SkipLauncher') {
        if (!$p.PSObject.Properties[$key]) { $p | Add-Member NoteProperty $key $defaults.$key }
    }
    if ($p.RenderMode -isnot [string] -or $p.EnhancedPreset -isnot [string] -or
        $p.SkipLauncher -isnot [bool] -or $p.RenderMode -notin 'Classic','Enhanced','Native' -or
        $p.EnhancedPreset -notin 'Enhanced3D','Sharper','ResourceSaving') { throw 'Unknown launch option.' }
    $p.RenderMode='Classic','Enhanced','Native' | Where-Object {$_ -eq $p.RenderMode}
    $p.EnhancedPreset='Enhanced3D','Sharper','ResourceSaving' | Where-Object {$_ -eq $p.EnhancedPreset}
    $p.Graphics='Auto','Native','D3D9On12' | Where-Object {$_ -eq $p.Graphics}
    return $p
}
function Save-PlayerSettings($Path,$Value) {
    $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Path))
    $tmp = $Path + '.' + [guid]::NewGuid().ToString('N')
    [IO.File]::WriteAllText($tmp,($Value | ConvertTo-Json -Depth 6))
    $null = Read-PlayerSettings $tmp
    if ([IO.File]::Exists($Path)) { [IO.File]::Replace($tmp,$Path,$Path+'.previous') }
    else { [IO.File]::Move($tmp,$Path) }
}
function Get-PlayerCommand($Value,[bool]$Diagnostics) {
    if ($Value.RenderMode -eq 'Native') {
        if ($Diagnostics) { return @('Launch-Native.ps1','-DiagnoseOnly') }
        return @('Launch-Native.ps1')
    }
    if ($Value.RenderMode -ne 'Classic') { throw 'Enhanced is disabled. Select Classic or Native.' }
    $argsList=@('Launch-DominionWars.ps1','-VisualPreset','Baseline','-FocusMode',$Value.Focus,
        '-GraphicsBackend',$Value.Graphics,'-RefreshRate',[string]$Value.Refresh)
    if ($Diagnostics) { $argsList += '-DiagnoseOnly' }
    return $argsList
}
