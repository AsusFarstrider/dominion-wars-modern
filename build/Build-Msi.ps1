# From the repository root: pwsh -NoProfile -File .\build\Build-Msi.ps1
$root=Split-Path -Parent $PSScriptRoot
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$manifest=Get-Content (Join-Path $PSScriptRoot 'MANIFEST.json') -Raw | ConvertFrom-Json
if($manifest.version -ne '0.9.0-alpha'){throw 'Update MSI identity for this release'}
$run=New-Item -ItemType Directory -Path (Join-Path $root ('releases/msi-'+[guid]::NewGuid().ToString('N')))
$msi=Join-Path $run.FullName 'DominionWarsModernizer-0.9.0-alpha.msi'
$work=New-Item -ItemType Directory -Path (Join-Path $run.FullName 'build')
$installer=New-Object -ComObject WindowsInstaller.Installer
function CallMember($obj,$name,$params,$mode='InvokeMethod'){
    try { $obj.GetType().InvokeMember($name,$mode,$null,$obj,$params) }
    catch { throw "$name $params $_" }
}
$db=CallMember $installer OpenDatabase @([string]$msi,3)
function SQL([string]$query){
    try {
        $view=CallMember $db OpenView @($query)
        $null=CallMember $view Execute @()
        $null=CallMember $view Close @()
    } catch {throw "$query -> $_"}
}
function Table($name,$columns,$key){
    SQL "CREATE TABLE ``$name`` ($columns PRIMARY KEY ``$key``)"
}
function Row($table,$columns,$values){
    $names=($columns.Split(',') | ForEach-Object {"``$_``"}) -join ','
    SQL "INSERT INTO ``$table`` ($names) VALUES ($values)"
}
Table Property '`Property` CHAR(72) NOT NULL, `Value` CHAR(0) NOT NULL LOCALIZABLE' Property
$properties=@{
    ProductCode='{2C41F83B-6E48-47DC-9B81-28690D0282A1}'
    UpgradeCode='{AF29B7A6-FF7D-4CF0-9932-80E29522E3B9}'
    ProductName='Dominion Wars Modernizer 0.9.0-alpha'
    ProductVersion='0.9.0'
    Manufacturer='Dominion Wars Modernizer'
    ProductLanguage='1033'
    INSTALLLEVEL='1'
}
$properties.SecureCustomProperties='DWOLDER;DWNEWER'
foreach($pair in $properties.GetEnumerator()){Row Property 'Property,Value' "'$($pair.Key)','$($pair.Value)'"}
SQL 'CREATE TABLE `Upgrade` (`UpgradeCode` CHAR(38) NOT NULL, `VersionMin` CHAR(20), `VersionMax` CHAR(20), `Language` CHAR(255), `Attributes` LONG NOT NULL, `Remove` CHAR(255), `ActionProperty` CHAR(72) NOT NULL PRIMARY KEY `UpgradeCode`, `VersionMin`, `VersionMax`, `Language`, `Attributes`)'
Row Upgrade 'UpgradeCode,VersionMax,Attributes,ActionProperty' "'$($properties.UpgradeCode)','$($properties.ProductVersion)',0,'DWOLDER'"
Row Upgrade 'UpgradeCode,VersionMin,Attributes,ActionProperty' "'$($properties.UpgradeCode)','$($properties.ProductVersion)',2,'DWNEWER'"
Table LaunchCondition '`Condition` CHAR(255) NOT NULL, `Description` CHAR(255) NOT NULL LOCALIZABLE' Condition
Row LaunchCondition 'Condition,Description' "'NOT DWNEWER OR Installed OR REMOVE~=`"ALL`"','A newer Modernizer setup version is installed.'"
Table Directory '`Directory` CHAR(72) NOT NULL, `Directory_Parent` CHAR(72), `DefaultDir` CHAR(255) NOT NULL LOCALIZABLE' Directory
Row Directory 'Directory,DefaultDir' "'TARGETDIR','SourceDir'"
Row Directory 'Directory,Directory_Parent,DefaultDir' "'LocalAppDataFolder','TARGETDIR','.'"
Row Directory 'Directory,Directory_Parent,DefaultDir' "'SetupDir','LocalAppDataFolder','DWMSetup|Dominion Wars Modernizer Setup:.'"
Table Component '`Component` CHAR(72) NOT NULL, `ComponentId` CHAR(38), `Directory_` CHAR(72) NOT NULL, `Attributes` SHORT NOT NULL, `Condition` CHAR(255), `KeyPath` CHAR(72)' Component
Row Directory 'Directory,Directory_Parent,DefaultDir' "'PayloadDir','SetupDir','payload'"
Row Directory 'Directory,Directory_Parent,DefaultDir' "'ToolsDir','PayloadDir','tools'"
Table Feature '`Feature` CHAR(38) NOT NULL, `Feature_Parent` CHAR(38), `Title` CHAR(64) LOCALIZABLE, `Description` CHAR(255) LOCALIZABLE, `Display` SHORT, `Level` SHORT NOT NULL, `Directory_` CHAR(72), `Attributes` SHORT NOT NULL' Feature
Row Feature 'Feature,Level,Attributes' "'Runtime',1,0"
SQL 'CREATE TABLE `FeatureComponents` (`Feature_` CHAR(38) NOT NULL, `Component_` CHAR(72) NOT NULL PRIMARY KEY `Feature_`, `Component_`)'
Table File '`File` CHAR(72) NOT NULL, `Component_` CHAR(72) NOT NULL, `FileName` CHAR(255) NOT NULL LOCALIZABLE, `FileSize` LONG NOT NULL, `Version` CHAR(72), `Language` CHAR(20), `Attributes` SHORT, `Sequence` SHORT NOT NULL' File
Table Media '`DiskId` SHORT NOT NULL, `LastSequence` SHORT NOT NULL, `DiskPrompt` CHAR(64) LOCALIZABLE, `Cabinet` CHAR(255), `VolumeLabel` CHAR(32), `Source` CHAR(72)' DiskId
$files=@('Setup.ps1','SetupRegistration.ps1','DominionWarsModernizer.ps1','LICENSE.txt','payload/DominionWarsInstall.psm1','payload/tools/i6comp.exe','payload/tools/I6COMP-LICENSE.txt')
# Read the runtime list as literals, without executing the installer.
$tokens=$errors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'installer/DominionWarsModernizer.ps1'),[ref]$tokens,[ref]$errors)
$list=$ast.Find({param($node) $node -is [Management.Automation.Language.AssignmentStatementAst] -and $node.Left.Extent.Text -eq '$script:ManagedNames'},$true)
foreach($item in $list.Right.FindAll({param($node) $node -is [Management.Automation.Language.StringConstantExpressionAst]},$true)){
    $files+='payload/'+$item.Value
}
$files+='Artwork.exe','WindowHost.exe'
if($errors -or $files.Count -ne 37){throw "Unexpected runtime inventory: $($files.Count)"}
$compiler=Join-Path $env:SystemRoot 'Microsoft.NET\Framework\v4.0.30319\csc.exe'
foreach($tool in 'WindowHost','Artwork'){
    $sourcePath=if($tool -eq 'Artwork'){'installer/Artwork.cs'}else{'src/WindowHost.cs'}
    $src=Join-Path $root $sourcePath
    if((Get-FileHash $src).Hash -ne ($manifest.files | Where-Object path -eq $sourcePath).sha256){throw "Invalid $tool source"}
    $bits=if($tool -eq 'Artwork'){'x86'}else{'anycpu'}
    & $compiler /nologo /target:winexe "/platform:$bits" "/out:$work\$tool.exe" $src
    if($LASTEXITCODE){throw "Build failed: $tool"}
}
$ddf=@('.Set Cabinet=ON','.Set Compress=ON','.Set CompressionType=MSZIP','.Set MaxDiskSize=0','.Set CabinetNameTemplate=runtime.cab','.Set DiskDirectoryTemplate=.')
$i=0
foreach($path in $files){
    # $path is the existing MSI path and component identity, not the checkout path.
    if($path -in 'WindowHost.exe','payload/WindowHost.exe','Artwork.exe'){
        $inputFile=Join-Path $work.FullName ([IO.Path]::GetFileName($path))
        $entry=@(Get-FileHash $inputFile | Select-Object @{n='sha256';e={$_.Hash}})
    }else{
        $sourcePath=if($path.StartsWith('payload/')){"src/$path"}elseif($path -eq 'LICENSE.txt'){$path}else{"installer/$path"}
        $inputFile=Join-Path $root $sourcePath
        $entry=@($manifest.files | Where-Object path -eq $sourcePath)
    }
    if($entry.Count -ne 1 -or $path -notmatch '^(payload/(tools/)?)?[a-zA-Z0-9 .-]+$'){throw "Invalid input: $path"}
    $i++
    $dir=if($path.StartsWith('payload/tools/')){'ToolsDir'}elseif($path.StartsWith('payload/')){'PayloadDir'}else{'SetupDir'}
    $name=[IO.Path]::GetFileName($path)
    $ext=[IO.Path]::GetExtension($name).TrimStart('.').Substring(0,[Math]::Min(3,[IO.Path]::GetExtension($name).Length-1))
    # Stable component identity per relative path across major upgrades.
    $sha=[Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes("DWModernizerSetup/$path"))
    $guid=([guid]::new([byte[]]$sha[0..15])).ToString('B').ToUpperInvariant()
    $id='F'+$guid.Replace('-','').Trim('{}')
    $copy=Copy-Item -LiteralPath $inputFile -Destination (Join-Path $work.FullName $id) -PassThru
    if($path -eq 'WindowHost.exe'){$hostFile=$id}
    if((Get-FileHash -LiteralPath $copy.FullName).Hash -ne $entry[0].sha256){throw "Hash mismatch: $path"}
    Row Component 'Component,ComponentId,Directory_,Attributes,KeyPath' "'C$id','$guid','$dir',0,'$id'"
    Row FeatureComponents 'Feature_,Component_' "'Runtime','C$id'"
    Row File 'File,Component_,FileName,FileSize,Attributes,Sequence' "'$id','C$id','DW$i.$ext|$name',$($copy.Length),0,$i"
    $ddf+=$id
}
$cab=Join-Path $work.FullName 'runtime.cab'
Push-Location $work.FullName
try {
    $ddf | Set-Content runtime.ddf -Encoding ascii
    & "$env:SystemRoot\System32\makecab.exe" /F runtime.ddf | Out-Null
    if ($LASTEXITCODE -or !(Test-Path $cab)){throw 'Cabinet failed'}
} finally {Pop-Location}
$stream=CallMember $installer CreateRecord @(1)
$null=CallMember $stream SetStream @(1,[string]$cab)
$v=CallMember $db OpenView @("INSERT INTO ``_Streams`` (``Name``,``Data``) VALUES ('runtime.cab',?)")
$null=CallMember $v Execute @($stream)
$null=CallMember $v Close @()
Row Media 'DiskId,LastSequence,Cabinet' "1,$i,'#runtime.cab'"
Table InstallExecuteSequence '`Action` CHAR(72) NOT NULL, `Condition` CHAR(255), `Sequence` SHORT' Action
$count=0
foreach($action in 'CostInitialize','FileCost','CostFinalize','InstallValidate','InstallInitialize','ProcessComponents','UnpublishFeatures','RemoveFiles','InstallFiles','RegisterUser','RegisterProduct','PublishFeatures','PublishProduct','InstallFinalize'){
    $count+=100
    Row InstallExecuteSequence 'Action,Sequence' "'$action',$count"
}
. (Join-Path $PSScriptRoot 'MsiWizard.ps1')
foreach($seq in 'InstallUISequence','InstallExecuteSequence'){
    Row $seq 'Action,Sequence' "'FindRelatedProducts',20"
    Row $seq 'Action,Sequence' "'LaunchConditions',40"
}
Row InstallExecuteSequence 'Action,Sequence' "'InstallExecute',850"
# Keep the old product registered until the replacement has committed.
Row InstallExecuteSequence 'Action,Condition,Sequence' "'RemoveExistingProducts','DWOLDER',1450"
$summary=CallMember $db SummaryInformation @(10) GetProperty
foreach($item in @{2='Installation Database';3=$properties.ProductName;4=$properties.Manufacturer;7='Intel;1033';9=[guid]::NewGuid().ToString('B').ToUpperInvariant();14=405;15=10;18='Dominion Wars Modernizer'}.GetEnumerator()){
    $null=CallMember $summary Property @($item.Key,$item.Value) SetProperty
}
$null=CallMember $summary Persist @()
$null=CallMember $db Commit @()
Write-Host $msi
