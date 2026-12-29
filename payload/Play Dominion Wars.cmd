@echo off
if not "%~1"=="" goto direct
if exist "%~dp0WindowHost.exe" (
    start "" "%~dp0WindowHost.exe"
    exit /b
)
start "" "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File "%~dp0Launcher.ps1"
exit /b %ERRORLEVEL%
:direct
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Launch-DominionWars.ps1" %*
set "DW_EXIT=%ERRORLEVEL%"
if not "%DW_EXIT%"=="0" pause
exit /b %DW_EXIT%
