[CmdletBinding()]
param([switch]$DiagnoseOnly,[switch]$PrepareOnly)
$ErrorActionPreference='Stop'
$logs=Join-Path $PSScriptRoot '.dw-launcher'
$null=[IO.Directory]::CreateDirectory($logs)
function Log-Native($message){
    Add-Content -LiteralPath (Join-Path $logs 'launcher.log') -Value "$(Get-Date -Format s) Native: $message" -Encoding UTF8
}
$locks=@()
$session=$null
$result=1
try {
    foreach($key in 'Display','Recovery'){
        $lock=[Threading.Mutex]::new($false,"Local\DominionWarsModernizer.$key")
        try { $held=$lock.WaitOne(0) } catch [Threading.AbandonedMutexException] { $held=$true }
        if(!$held){$lock.Dispose(); throw 'A launcher, Setup or recovery session is active.'}
        $locks+=$lock
    }
    if(Get-Process ds9dw -ErrorAction SilentlyContinue | Where-Object SessionId -eq ([Diagnostics.Process]::GetCurrentProcess().SessionId)){throw 'Close Dominion Wars first.'}
    . (Join-Path $PSScriptRoot 'NativeRuntime.ps1')
    $original=Get-NativeInputs
    foreach($file in 'ds9dw.exe','binkw32.dll'){
        if((Get-FileHash -LiteralPath (Join-Path $PSScriptRoot $file)).Hash -ne $original[$file]){throw "Native requires North American 1.04: $file differs."}
    }
    if($PrepareOnly -and !$DiagnoseOnly){
        Initialize-NativeRuntime $PSScriptRoot
    } else {
        Import-Module (Join-Path $PSScriptRoot 'DominionWarsLauncher.psm1') -Force
        Import-Module (Join-Path $PSScriptRoot 'DominionWarsFocus.psm1') -Force
        Initialize-DominionWarsDisplay
        $device=[DominionWarsDisplayMode]::GetPrimaryDevice()
        $mode=[DominionWarsDisplayMode]::GetCurrent($device)
        $size="$($mode.dmPelsWidth)x$($mode.dmPelsHeight)"
        $gpu=[DominionWarsDisplayMode]::CanCreateD3D12Device()
        $supported=$gpu -and $size -in '1920x1080','2560x1440' -and !$mode.dmPositionX -and !$mode.dmPositionY -and $mode.dmBitsPerPel -eq 32
        @{RenderMode='Native';Primary=$device;Size=$size;D3D12=$gpu;Supported=$supported;Engine=$nativeEngine} |
            ConvertTo-Json | Set-Content -LiteralPath (Join-Path $logs 'diagnostics.json') -Encoding UTF8
        if(!$DiagnoseOnly){
            if(!$supported){throw "Native needs a 1080p or 1440p primary display and Direct3D 12. Try Classic."}
            Log-Native "Preparing $size"
            $stage=Initialize-NativeRuntime $PSScriptRoot
            $exe=Join-Path $stage 'ds9dw.exe'
            foreach($var in (Get-DominionWarsFocusEnvironmentNames)){[Environment]::SetEnvironmentVariable($var,$null,'Process')}
            Get-ChildItem Env: | Where-Object Name -Match '^(DW_REMASTER_|QFR_|DW_EXPERIMENTAL_)' | ForEach-Object { [Environment]::SetEnvironmentVariable($_.Name,$null,'Process') }
            $env:DW_REMASTER_OUTPUT_WIDTH=$mode.dmPelsWidth
            $env:DW_REMASTER_OUTPUT_HEIGHT=$mode.dmPelsHeight
            $env:DW_EXPERIMENTAL_FOCUS_GUARD='1'
            Initialize-DominionWarsFocusInput
            if($device -ne [DominionWarsDisplayMode]::GetPrimaryDevice() -or !$mode.Equals([DominionWarsDisplayMode]::GetCurrent($device))){throw 'Display changed during setup. Retry Play.'}
            $since=Get-Date
            $game=Start-Process -FilePath $exe -WorkingDirectory $stage -PassThru
            try {
                Log-Native "Started PID $($game.Id)"
                $null=$game.Handle
                try { $session=Start-DominionWarsFocusInputSession -AdaptiveEngine -Process $game -GamePath $exe }
                catch { Log-Native "Keyboard assist unavailable: $($_.Exception.Message)" }
                while($session -and !$game.WaitForExit(100)){
                    foreach($msg in @(Update-DominionWarsFocusInputSession $session)){Log-Native $msg}
                }
            } finally {
                if(!$game.HasExited){$game.WaitForExit()}
                Stop-DominionWarsFocusInputSession $session
            }
            $game.Refresh()
            $ledger=Join-Path $env:LOCALAPPDATA 'Dominion Wars Modernizer\Rendering'
            $ready=Get-ChildItem -LiteralPath $ledger -Filter "rendering-$($game.Id)-*.ndjson" -ErrorAction SilentlyContinue |
                Where-Object LastWriteTime -ge $since | Select-String -SimpleMatch 'functional_ready' -List
            Log-Native "Exit $($game.ExitCode); functional_ready=$([bool]$ready)"
            if($game.ExitCode){throw "Game exited with code $($game.ExitCode). Try Classic."}
        }
    }
    $result=0
} catch {
    Log-Native "ERROR: $($_.Exception.Message)"
    Write-Warning $_.Exception.Message
} finally {
    foreach($lock in $locks){$lock.ReleaseMutex();$lock.Dispose()}
}
exit $result
