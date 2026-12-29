# One per-user Windows Apps entry for each game directory.
function Get-DWSetupKey([string]$GameRoot) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $normalized = [IO.Path]::GetFullPath($GameRoot).TrimEnd('\').ToUpperInvariant()
        $id = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($normalized))).Replace('-','')
        return "Software\Microsoft\Windows\CurrentVersion\Uninstall\DWModernizer-$id"
    } finally { $sha.Dispose() }
}

function Register-DWSetup([string]$GameRoot,[string]$Source) {
    $cache = Join-Path $GameRoot '.dw-modernizer\DominionWarsSetup.exe'
    if ($Source -ne $cache) {
        $copy = $cache + '.' + [guid]::NewGuid().ToString('N')
        [IO.File]::Copy($Source,$copy)
        if ((Get-FileHash -LiteralPath $copy).Hash -ne (Get-FileHash -LiteralPath $Source).Hash) {
            throw 'The maintenance copy could not be verified.'
        }
        if ([IO.File]::Exists($cache)) { [IO.File]::Replace($copy,$cache,$copy+'.bak'); [IO.File]::Delete($copy+'.bak') }
        else { [IO.File]::Move($copy,$cache) }
    }
    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey((Get-DWSetupKey $GameRoot))
    try {
        $key.SetValue('DisplayName','Dominion Wars Modernizer')
        $key.SetValue('DisplayVersion','0.9.0-alpha')
        $key.SetValue('InstallLocation',$GameRoot)
        $key.SetValue('DisplayIcon','"'+$cache+'",0')
        $key.SetValue('UninstallString','"'+$cache+'" /remove')
        $key.SetValue('ModifyPath','"'+$cache+'" /repair')
        $key.SetValue('NoRepair',1)
    } finally { $key.Dispose() }
}

function Unregister-DWSetup([string]$GameRoot) {
    $name = Get-DWSetupKey $GameRoot
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($name)
    if (!$key) { return }
    try { $owned = $key.GetValue('InstallLocation') -eq $GameRoot }
    finally { $key.Dispose() }
    if ($owned) { [Microsoft.Win32.Registry]::CurrentUser.DeleteSubKey($name,$false) }
}
