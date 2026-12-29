param([Parameter(Mandatory)][string]$VerifiedGame)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$game=Join-Path $root ('.test-native-'+[guid]::NewGuid().ToString('N'))
$installer=Join-Path $root 'installer\DominionWarsModernizer.ps1'
$private=Join-Path $game '.dw-native'
function Prepare {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $game 'Launch-Native.ps1') -PrepareOnly
    if($LASTEXITCODE){throw 'Stage failed'}
}
function Check-Saves {
    foreach($folder in $game,$private){
        if([IO.File]::ReadAllText((Join-Path $folder 'AutoSave.sav')) -ne $folder){throw 'Save changed'}
    }
    if((Get-FileHash -LiteralPath (Join-Path $game 'ds9dw.exe')).Hash -ne $stock){throw 'Original changed'}
}
& $installer Install -SourcePath $VerifiedGame -Destination $game -NoDesktopShortcut
$stock=(Get-FileHash -LiteralPath (Join-Path $game 'ds9dw.exe')).Hash
Prepare
foreach($folder in $game,$private){
    $save=Join-Path $folder 'AutoSave.sav'
    if(Test-Path -LiteralPath $save){throw 'Unexpected existing save'}
    [IO.File]::WriteAllText($save,$folder)
}
Prepare
& $installer Repair -Destination $game -NoDesktopShortcut
Check-Saves
& $installer Uninstall -Destination $game
Check-Saves
if(Test-Path (Join-Path $private 'ds9dw.exe')){throw 'Generated engine not removed'}
& $installer Install -SourcePath $game -Destination $game -NoDesktopShortcut
Prepare
Check-Saves
$ini=Join-Path $private 'DDrawCompat-ds9dw.ini'
[IO.File]::AppendAllText($ini,"# Changed")
try { Prepare; throw 'Unexpected acceptance' } catch { if($_.Exception.Message -ne 'Stage failed'){throw} }
& $installer Uninstall -Destination $game
Check-Saves
if(!(Test-Path $ini)){throw 'Changed profile removed'}
Write-Host 'PASS: Native staging, repair, removal, reinstall, tamper refusal and save preservation.'
