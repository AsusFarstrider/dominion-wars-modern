# Native uses a private game directory. Only fixed, hash-matched files are disposable.
$nativeEngine='E81AACB185E755C6478C06516BF0D442B7B95EDC1F3A3603BFC7ECDA1C777023'
$nativePackage='17D1C6E86F53B9CA3CFDB190199C9D2CD37E3BAF2276478C2A7DFA97B322FA0C'
function Get-NativeInputs {
    if((Get-FileHash -LiteralPath (Join-Path $PSScriptRoot 'NativeOriginals.json')).Hash -ne 'F44C278EA8BF7FD1B0ED8E4601D127EC0A235A0898E10D61EF6F9135921E45C4'){throw 'Original inventory damaged.'}
    $inventory=@{}
    $data=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'NativeOriginals.json') | ConvertFrom-Json
    foreach($item in $data.PSObject.Properties){
        if($item.Name -notmatch '^(rs/[\w-]+/[\w.-]+|ds9dw.exe|binkw32.dll|GameSpy.ico|gizmolog.ico)$' -or
            $item.Name -match '\.\.|\.sav$' -or $item.Value -notmatch '^[a-f0-9]{64}$'){throw 'Invalid original file inventory.'}
        $inventory[$item.Name]=$item.Value
    }
    if($inventory.Count -ne 29){throw 'Incomplete file inventory.'}
    return $inventory
}
function Assert-NativePath($Path) {
    $item=Get-Item -LiteralPath $Path -Force
    while($item){
        if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Redirected Native path refused: $Path"}
        if($item -is [IO.DirectoryInfo]){$item=$item.Parent}else{$item=$item.Directory}
    }
}
function Get-NativeRecord($Folder) {
    $path=Join-Path $Folder '.managed-native.json'
    Assert-NativePath $path
    $record=Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
    if($record.Schema -ne 1 -or $record.Folder -ne $Folder -or $record.Engine -ne $nativeEngine){throw 'Unrecognized Native folder. Preserving it.'}
    return $record
}
function Remove-NativeRuntime($Base) {
    $folder=Join-Path $Base '.dw-native'
    $record=Get-NativeRecord $folder
    $files=Get-NativeInputs
    $files['ds9dw.exe']=$nativeEngine
    $files['ddraw.dll']=$record.Wrapper
    $files['DDrawCompat-ds9dw.ini']=$record.Profile
    $dirs=@()
    foreach($name in $files.Keys){
        $path=Join-Path $folder $name
        if(![IO.File]::Exists($path)){continue}
        Assert-NativePath $path
        if((Get-FileHash -LiteralPath $path).Hash -eq $files[$name]){
            [IO.File]::Delete($path)
            if($name -like 'rs/*'){ $dirs+=Split-Path -Parent $path }
        }
    }
    foreach($dir in @(($dirs | Sort-Object -Unique)) + @((Join-Path $folder 'rs'),$folder)){
        if([IO.Directory]::Exists($dir)){
            Assert-NativePath $dir
            # Keep ownership alongside retained saves for later reinstall.
            if($dir -eq $folder -and [IO.Directory]::GetFileSystemEntries($dir).Length -eq 1){
                [IO.File]::Delete((Join-Path $folder '.managed-native.json'))
            }
            if(![IO.Directory]::GetFileSystemEntries($dir).Length){[IO.Directory]::Delete($dir,$false)}
        }
    }
    if([IO.Directory]::Exists($folder)){Write-Warning "Native saves, preferences or modified files retained at $folder"}
}
function Initialize-NativeRuntime([string]$Base) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip=Join-Path $Base 'NativeProvider.zip'
    if((Get-FileHash -LiteralPath $zip).Hash -ne $nativePackage){throw 'Native package missing or damaged. Run Repair.'}
    $folder=Join-Path $Base '.dw-native'
    $inputs=Get-NativeInputs
    Assert-NativePath $Base
    $fresh=![IO.Directory]::Exists($folder)
    if(!$fresh){ $record=Get-NativeRecord $folder }
    $id=[guid]::NewGuid().ToString('N')
    $tools=Join-Path $Base ('.dw-tools-'+$id)
    [IO.Compression.ZipFile]::ExtractToDirectory($zip,$tools)
    try {
        if((Get-FileHash -LiteralPath (Join-Path $tools 'native-manifest.json')).Hash -ne '5C98B3BABB7FAB5E4282269E7B2E18EB853E8C646DC735CC7881C81F44A7BA12'){throw 'Native manifest mismatch.'}
        $provider=Get-Content -Raw -LiteralPath (Join-Path $tools 'native-manifest.json') | ConvertFrom-Json
        if ($provider.engineSha256 -ne $nativeEngine){throw 'Incorrect Native engine recipe.'}
        foreach($entry in $provider.files.PSObject.Properties){
            if((Get-FileHash -LiteralPath (Join-Path $tools $entry.Name)).Hash -ne $entry.Value){throw 'Native provider damaged.'}
        }
        $expected=$inputs.Clone()
        $expected['ds9dw.exe']=$nativeEngine
        $expected['ddraw.dll']=$provider.files.'ddraw.dll'
        $expected['DDrawCompat-ds9dw.ini']=$provider.files.'DDrawCompat-ds9dw.ini'
        $stage=$folder
        $missing=@()
        if(!$fresh){
            foreach($name in $expected.Keys){
                $path=Join-Path $folder $name
                if(![IO.File]::Exists($path)){ $missing+=$name; continue }
                Assert-NativePath $path
                if((Get-FileHash -LiteralPath $path).Hash -ne $expected[$name]){throw "Native file differs: $name. Preserved. Try Classic."}
            }
            if(!$missing.Count){return $folder}
        }
        if($fresh -or $missing.Count){
            $stage=Join-Path $Base ('.dw-stage-'+$id)
            $null=New-Item -ItemType Directory -Path $stage
            foreach ($name in $inputs.Keys){
                $src=Join-Path $Base $name
                $dest=Join-Path $stage $name
                Assert-NativePath $src
                $null=[IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dest))
                [IO.File]::Copy($src,$dest,$false)
                if((Get-FileHash -LiteralPath $dest).Hash -ne $inputs[$name]){throw "Original file differs: $name. Classic remains available."}
            }
            & (Join-Path $tools 'Prepare-Native.ps1') -Stage $stage -IsolatedStage | Out-Host
        }
        foreach ($name in $expected.Keys){
            $path=Join-Path $stage $name
            Assert-NativePath $path
            if((Get-FileHash -LiteralPath $path).Hash -ne $expected[$name]){throw "Native file mismatch: $name. Use Classic until repaired."}
        }
        if($fresh){
            $record=@{Schema=1;Folder=$folder;Engine=$nativeEngine;Wrapper=$expected['ddraw.dll'];Profile=$expected['DDrawCompat-ds9dw.ini']}
            [IO.File]::WriteAllText((Join-Path $stage '.managed-native.json'),($record|ConvertTo-Json))
            [IO.Directory]::Move($stage,$folder)
        } else {
            foreach($name in $missing){
                $dest=Join-Path $folder $name
                $parent=[IO.Path]::GetDirectoryName($dest)
                $ancestor=$parent
                while(![IO.Directory]::Exists($ancestor)){$ancestor=[IO.Path]::GetDirectoryName($ancestor)}
                Assert-NativePath $ancestor
                $null=[IO.Directory]::CreateDirectory($parent)
                Assert-NativePath $parent
                [IO.File]::Copy((Join-Path $stage $name),$dest,$false)
            }
        }
        return $folder
    } finally {
        # Only the temporary, verified provider extraction; never the game or save tree.
        foreach($temp in @($tools,(Join-Path $Base ('.dw-stage-'+$id)))){
            if([IO.Directory]::Exists($temp)){
                Assert-NativePath $temp
                if((Split-Path $temp -Parent) -ne $Base){throw 'Unexpected staging location.'}
                [IO.Directory]::Delete($temp,$true)
            }
        }
    }
}
