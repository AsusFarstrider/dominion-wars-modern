$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'installer\SetupRegistration.ps1')
$id=[guid]::NewGuid().ToString('N')
$game=Join-Path $root ".test-registration-rollback-$id"
$cache=Join-Path $game 'note.txt'
New-Item -ItemType Directory -Path $game | Out-Null
[IO.File]::WriteAllText($cache,'test only')
# Never create a real Windows Apps registration.
$testKey="Software\DWModernizerLab-$id"
function Get-DWSetupKey { $testKey }
function Write-DWSetupValues($key,$gameRoot,$cache) {
    $key.SetValue('DisplayName','new')
    $key.SetValue('DisplayVersion','replacement')
    throw 'Simulated registry failure'
}
$hive=[Microsoft.Win32.Registry]::CurrentUser
function Invoke-Failure {
    try { Set-DWSetupEntry $game $cache; throw 'Registration unexpectedly succeeded' }
    catch { if ($_.Exception.Message -ne 'Simulated registry failure') { throw } }
}
try {
    Invoke-Failure
    if($hive.OpenSubKey($testKey)){throw 'Partial key survived'}
    $k=$hive.CreateSubKey($testKey)
    try {
        $k.SetValue('InstallLocation',$game)
        $k.SetValue('DisplayName','prior')
        $k.SetValue('NoRepair',1)
        $k.SetValue('Other','keep')
    } finally { $k.Dispose() }
    Invoke-Failure
    $k=$hive.OpenSubKey($testKey)
    try {
        if($k.GetValue('DisplayName') -ne 'prior' -or $k.GetValue('DisplayVersion') -or
            $k.GetValueKind('NoRepair') -ne 'DWord' -or $k.GetValue('Other') -ne 'keep'){throw 'Registration not restored'}
    } finally { $k.Dispose() }
    Write-Host 'PASS fresh and prior registry rollback'
} finally { $hive.DeleteSubKey($testKey,$false) }
