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
    $copy = $cache + '.' + [guid]::NewGuid().ToString('N')
    $previous = $copy + '.bak'
    $promoted = $false
    $replaced = $false
    try {
        if ($Source -ne $cache) {
            [IO.File]::Copy($Source,$copy)
            if ((Get-FileHash -LiteralPath $copy -ErrorAction Stop).Hash -ne (Get-FileHash -LiteralPath $Source -ErrorAction Stop).Hash) {
                throw 'The maintenance copy could not be verified.'
            }
            $replaced = [IO.File]::Exists($cache)
            if ($replaced) { [IO.File]::Replace($copy,$cache,$previous) }
            else { [IO.File]::Move($copy,$cache) }
            $promoted = $true
        }
        if (-not [IO.File]::Exists($cache)) { throw 'Maintenance executable missing before Windows Apps registration.' }
        Set-DWSetupEntry $GameRoot $cache
    } catch {
        if ($promoted) {
            if (!$replaced) { [IO.File]::Delete($cache) }
            elseif ([IO.File]::Exists($cache)) { [IO.File]::Replace($previous,$cache,$copy) }
            else { [IO.File]::Move($previous,$cache) }
        }
        throw
    } finally {
        try { [IO.File]::Delete($copy) } catch { Write-Warning "Temporary maintenance file retained: $copy" }
    }
    if ($replaced) {
        try { [IO.File]::Delete($previous) } catch { Write-Warning "Previous setup retained: $previous" }
    }
}

function Set-DWSetupEntry([string]$GameRoot,[string]$cache) {
    $name = Get-DWSetupKey $GameRoot
    $hive = [Microsoft.Win32.Registry]::CurrentUser
    $key = $hive.OpenSubKey($name,$true)
    $created = $null -eq $key
    if ($created) { $key = $hive.CreateSubKey($name) }
    $old = @{}
    $fields = 'DisplayName','DisplayVersion','InstallLocation','DisplayIcon','UninstallString','ModifyPath','NoRepair'
    try {
        if (!$created -and $key.GetValue('InstallLocation') -ne $GameRoot) { throw 'Windows Apps entry belongs to a different folder.' }
        foreach ($field in $fields) {
            if ($key.GetValueNames() -contains $field) {
                $old[$field] = @($key.GetValue($field,$null,'DoNotExpandEnvironmentNames'),$key.GetValueKind($field))
            }
        }
        try {
            Write-DWSetupValues $key $GameRoot $cache
            if (![IO.File]::Exists($cache)) { throw 'Maintenance copy unavailable after registration.' }
        } catch {
            if ($created) {
                $key.Dispose()
                $hive.DeleteSubKey($name,$false)
            } else {
                foreach ($field in $fields) {
                    if ($old.ContainsKey($field)) { $key.SetValue($field,$old[$field][0],$old[$field][1]) }
                    else { $key.DeleteValue($field,$false) }
                }
            }
            throw
        }
    } finally { $key.Dispose() }
}

function Write-DWSetupValues($key,[string]$GameRoot,[string]$cache) {
        $key.SetValue('DisplayName','Dominion Wars Modernizer')
        $key.SetValue('DisplayVersion','0.9.0-alpha')
        $key.SetValue('InstallLocation',$GameRoot)
        $key.SetValue('DisplayIcon','"'+$cache+'",0')
        $key.SetValue('UninstallString','"'+$cache+'" /remove')
        $key.SetValue('ModifyPath','"'+$cache+'" /repair')
        $key.SetValue('NoRepair',1)
}

function Unregister-DWSetup([string]$GameRoot) {
    $name = Get-DWSetupKey $GameRoot
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($name)
    if (!$key) { return }
    try { $owned = $key.GetValue('InstallLocation') -eq $GameRoot }
    finally { $key.Dispose() }
    if (!$owned) { throw 'Windows Apps entry does not match the selected folder.' }
    [Microsoft.Win32.Registry]::CurrentUser.DeleteSubKey($name,$false)
}
