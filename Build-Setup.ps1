[CmdletBinding()]
param([string]$OutputDirectory)
$ErrorActionPreference='Stop'
if (!$OutputDirectory) { $OutputDirectory = Join-Path $PSScriptRoot ('releases\setup-' + [datetime]::Now.ToString('yyyyMMdd-HHmmss')) }
$OutputDirectory = [IO.Path]::GetFullPath($OutputDirectory)
$exe = Join-Path $OutputDirectory 'DominionWarsSetup.exe'
if ([IO.File]::Exists($exe)) { throw "Already exists: $exe" }
$zip = Join-Path $OutputDirectory 'source.zip'
$release = & (Join-Path $PSScriptRoot 'Build-Release.ps1') -OutputPath $zip
$digest = Join-Path $OutputDirectory 'source.sha256'
[IO.File]::WriteAllText($digest,$release.Hash)
$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
& $compiler /nologo /target:winexe /platform:anycpu /optimize+ /reference:System.IO.Compression.dll /reference:System.IO.Compression.FileSystem.dll "/resource:$zip,package" "/resource:$digest,digest" "/out:$exe" (Join-Path $PSScriptRoot 'SetupHost.cs')
if ($LASTEXITCODE) { throw 'Setup compilation failed.' }
$probe = Start-Process -FilePath $exe -ArgumentList '/verify' -Wait -PassThru -WindowStyle Hidden
if ($probe.ExitCode) { throw 'Embedded package or wizard verification failed.' }
Get-FileHash -LiteralPath $exe
