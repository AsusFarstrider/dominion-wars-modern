using namespace System.Windows.Forms
using namespace System.Drawing
[CmdletBinding()]
param([string]$Destination = (Join-Path $env:LOCALAPPDATA 'Dominion Wars'),
    [ValidateSet('Install','Repair','Remove')][string]$Mode='Install',
    [string]$SetupExe, [switch]$VerifyOnly, [switch]$CleanupOnExit, [switch]$Msi)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Application]::EnableVisualStyles()
$engine = Join-Path $PSScriptRoot 'DominionWarsModernizer.ps1'
if ($SetupExe) {
    $env:DW_SETUP_SOURCE = [IO.Path]::GetDirectoryName($SetupExe)
}
$logFolder = Join-Path $env:LOCALAPPDATA 'Dominion Wars Modernizer\InstallLogs'
$lastFolder = Join-Path $env:LOCALAPPDATA 'Dominion Wars Modernizer\last-folder.txt'
$binding = Join-Path $env:LOCALAPPDATA 'Dominion Wars Modernizer\msi-folder.txt'
if ($Msi) {
    # MSI maintenance must never guess a destination from the last standalone setup.
    if ([IO.File]::Exists($binding)) {
        $Destination = [IO.File]::ReadAllText($binding)
        if ($Destination -notmatch '^[A-Za-z]:\\') { throw 'Invalid MSI game folder record.' }
    }
    if ($Mode -eq 'Remove') {
        if (![IO.File]::Exists($binding)) { exit 0 }
        try {
            if ([IO.File]::Exists((Join-Path $Destination '.dw-modernizer\state.json'))) {
                & $engine Uninstall -Destination $Destination -NonInteractive
            } elseif (![IO.Directory]::Exists($Destination) -or [IO.File]::Exists((Join-Path $Destination 'Launcher.ps1'))) {
                throw 'The game folder or installation record is unavailable. Restore access and retry.'
            }
            [IO.File]::Delete($binding)
            exit 0
        } catch {
            [MessageBox]::Show($_.Exception.Message,'Modernizer removal stopped') | Out-Null
            exit 2
        }
    }
    if (![IO.File]::Exists($binding)) { $Mode='Install' }
}
$wizard = @{
    Page=''; Worker=$null; Operation=''; Installed=$false; Existing=$false
    LoadedFolder=''; MessageIndex=0; Success=$false; Partial=$false
}
$form = [Form]::new()
$form.Text = 'Dominion Wars Modernizer Setup - 0.9.0 alpha'
$form.Font = [SystemFonts]::MessageBoxFont
$form.ClientSize = [Size]::new(600,460)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.Icon = [SystemIcons]::Application
$form.AutoScaleMode = 'Dpi'
$form.AutoScaleDimensions = [SizeF]::new(96,96)

function New-SetupControl($Parent,$Kind,$Caption,$X,$Y,$Width,$Height=26) {
    $item = New-Object ("System.Windows.Forms." + $Kind)
    $item.SetBounds($X,$Y,$Width,$Height)
    $item.Text = $Caption
    if ($Kind -eq 'Label') { $item.UseMnemonic = $false }
    if ($Kind -eq 'ComboBox') { $item.DropDownStyle = 'DropDownList' }
    $Parent.Controls.Add($item)
    return $item
}
function New-SetupPage {
    $panel = New-SetupControl $form Panel '' 28 91 544 298
    $panel.Visible = $false
    return $panel
}
$header = New-SetupControl $form Panel '' 0 0 600 72
$header.BackColor = [Color]::White
$title = New-SetupControl $header Label '' 24 12 510 25
$title.Font = [Font]::new('Segoe UI',11,[FontStyle]::Bold)
$subtitle = New-SetupControl $header Label '' 39 39 500 26
$symbol = New-SetupControl $header PictureBox '' 542 18 36 36
$symbol.Image = [SystemIcons]::Information.ToBitmap()
foreach ($y in 72,396) {
    $rule = New-SetupControl $form Label '' 0 $y 600 2
    $rule.BorderStyle = 'Fixed3D'
}
$back = New-SetupControl $form Button '< &Back' 291 414 92 30
$next = New-SetupControl $form Button '&Next >' 386 414 92 30
$cancel = New-SetupControl $form Button 'Cancel' 490 414 92 30
$form.AcceptButton = $next
$form.CancelButton = $cancel
$cancel.DialogResult = 'None'

$pages = @{}
foreach ($name in 'Folder','Media','Maintenance','Review','Progress','Result') {
    $pages[$name] = New-SetupPage
}
$page = $pages.Folder
$null = New-SetupControl $page Label 'Choose where to install Dominion Wars, or select your existing game folder to repair or remove the Modernizer.' 0 4 536 49
$null = New-SetupControl $page Label 'Game folder' 0 68 500 21
$folder = New-SetupControl $page TextBox $Destination 0 91 435
$browse = New-SetupControl $page Button '&Browse...' 445 88 96 28
$null = New-SetupControl $page Label 'For a new installation, enter a new folder name. You will need your North American retail CD or mounted disc image and the official 1.04 patch.' 0 144 528 62
$null = New-SetupControl $page Label 'Already have version 1.04? Select the folder that contains ds9dw.exe.' 0 221 530 49

$page = $pages.Media
$null = New-SetupControl $page Label 'Insert your CD or mount your disc image as a CD/DVD drive. Leave it available until Setup finishes.' 0 4 532 47
$null = New-SetupControl $page Label 'Disc drive' 0 60 500 20
$drive = New-SetupControl $page ComboBox '' 0 83 435
$scan = New-SetupControl $page Button '&Rescan' 445 80 96 28
$null = New-SetupControl $page Label 'Official North American 1.04 patch (ds9dw1to4.exe)' 0 131 525 21
$patch = New-SetupControl $page TextBox '' 0 155 435
$pickPatch = New-SetupControl $page Button '&Browse...' 445 152 96 28
$mediaNote = New-SetupControl $page Label '' 0 207 532 75

$page = $pages.Maintenance
$repair = New-SetupControl $page RadioButton '&Repair' 0 35 520
$repair.Checked = $true
$null = New-SetupControl $page Label 'Restore the packaged files without removing launcher preferences.' 22 65 510 40
$remove = New-SetupControl $page RadioButton '&Remove Modernizer' 0 170 520
$null = New-SetupControl $page Label 'Remove managed files and the managed shortcut. Keep the game, saved games and logs.' 22 200 510 57

$shortcut = New-SetupControl $pages.Review CheckBox 'Create a &desktop shortcut' 0 250 530 30
$shortcut.Checked = $true
$review = New-SetupControl $pages.Review Label '' 0 0 540 245
$stage = New-SetupControl $pages.Progress Label '' 0 0 535 60
$bar = New-SetupControl $pages.Progress ProgressBar '' 0 65 534 19
$bar.Style = 'Marquee'
$elapsed = New-SetupControl $pages.Progress Label '' 0 96 530
$details = New-SetupControl $pages.Progress TextBox '' 0 126 535 162
$details.Multiline = $true
$details.Height = 162
$details.ReadOnly = $true
$details.ScrollBars = 'Vertical'
$result = New-SetupControl $pages.Result TextBox '' 0 4 536 221
$result.Multiline = $true
$result.Height = 221
$result.ReadOnly = $true
$result.ScrollBars = 'Vertical'
$logs = New-SetupControl $pages.Result Button 'Open setup &logs' 0 245 150 30
$logs.Add_Click({ if (Test-Path -LiteralPath $logFolder) { Invoke-Item -LiteralPath $logFolder } })
$timer = [Timer]::new()
$timer.Interval = 250

function Show-SetupPage($Name,$Heading,$Description) {
    if ($wizard.Page) { $pages[$wizard.Page].Visible = $false }
    $wizard.Page = $Name
    $pages[$Name].Visible = $true
    $title.Text = $Heading
    $subtitle.Text = $Description
    $back.Enabled = $Name -notin 'Folder','Progress','Result'
    $next.Enabled = $Name -ne 'Progress'
    $next.Text = '&Next >'
    $cancel.Enabled = $Name -notin 'Progress','Result'
    if ($Name -eq 'Result') {
        $next.Text = '&Finish'
        $back.Enabled = -not ($wizard.Success -or $wizard.Partial)
        $logs.Enabled = Test-Path -LiteralPath $logFolder
    }
    $null = $next.Select()
}
function Show-SetupFolder {
    Show-SetupPage Folder 'Dominion Wars Modernizer Setup' 'Choose a destination folder to begin.'
}
function Show-SetupMaintenance {
    Show-SetupPage Maintenance 'Repair or remove' 'Select the maintenance operation to perform.'
}
function Show-SetupError($Message) {
    $null = [MessageBox]::Show($form,[string]$Message,$form.Text,'OK','Warning')
}
function Start-SetupWork($Action,$Options) {
    $worker = [PowerShell]::Create()
    try {
        $null = $worker.AddCommand($engine).AddParameter('Action',$Action).AddParameter('NonInteractive').AddParameters($Options)
        $wizard.Action = $Action
        $wizard.MessageIndex = 0
        $wizard.Started = [Diagnostics.Stopwatch]::StartNew()
        $wizard.Pending = $worker.BeginInvoke()
        $wizard.Worker = $worker
        $timer.Start()
    } catch { $worker.Dispose(); throw }
}
function Show-SetupMedia {
    Show-SetupPage Media 'Locate the game files' 'Setup will verify the original disc and patch before installing.'
    $mediaNote.Text = 'Looking for the disc and patch...'
    $drive.Items.Clear()
    foreach ($disk in [IO.DriveInfo]::GetDrives()) {
        if ($disk.DriveType -eq 'CDRom') { $null = $drive.Items.Add($disk.Name) }
    }
    $next.Enabled = $back.Enabled = $scan.Enabled = $false
    Start-SetupWork Discover @{}
}
function Get-SetupRequest {
    $options = @{Destination=$folder.Text}
    $action = if ($wizard.Installed) { 'Repair' } else { 'Install' }
    if ($wizard.Installed -and $remove.Checked) { $action = 'Uninstall' }
    if ($action -eq 'Install') {
        if ($wizard.Existing) { $options.SourcePath = $folder.Text }
        else {
            $options.MediaPath = $drive.SelectedItem
            $options.PatchPath = $patch.Text
        }
        $options.NoDesktopShortcut = -not $shortcut.Checked
    }
    return @{Action=$action; Options=$options}
}
function Show-SetupReview {
    $request = Get-SetupRequest
    $label = if ($request.Action -eq 'Uninstall') { 'Remove' } else { $request.Action }
    Show-SetupPage Review "Ready to $($label.ToLowerInvariant())" "Click $label to continue, or Back to review your choices."
    $next.Text = "&$label"
    $review.AutoEllipsis = $true
    if ($request.Action -eq 'Uninstall') { $null = $back.Select() }
    $lines = @('Game folder', $folder.Text,'')
    if ($request.Action -eq 'Uninstall') {
        $lines += 'Setup will remove the Modernizer and restore backed-up originals. Your game and saves will remain.'
    } else {
        if ($request.Options.MediaPath) { $lines += @("Disc drive   $($drive.Text)", "Patch   $($patch.Text)",'') }
        $lines += 'Setup installs all compatibility components. Play uses recommended settings unless you have saved preferences.'
        if ($wizard.Installed) { $lines += 'Setup replaces managed files and resets custom profile edits. Back up any customizations first.' }
    }
    $shortcut.Visible = -not $wizard.Installed
    $review.Text = $lines -join [Environment]::NewLine
}

function Open-SetupDestination {
    $path = $folder.Text.Trim().Trim('"')
    if ($path.StartsWith('%')) { $path = [Environment]::ExpandEnvironmentVariables($path) }
    if ($path -notmatch '^[a-zA-Z]:[\\/]') { throw 'Choose a game folder on a local drive.' }
    $path = [IO.Path]::GetFullPath($path).TrimEnd('\')
    if ($path.Length -le 3) { throw 'Choose a game folder inside the drive.' }
    $folder.Text = $path
    $manifest = Join-Path $path '.dw-modernizer\state.json'
    $wizard.Installed = Test-Path -LiteralPath $manifest -PathType Leaf
    $wizard.Existing = Test-Path -LiteralPath (Join-Path $path 'ds9dw.exe') -PathType Leaf
    if (-not $wizard.Installed -and ($Mode -ne 'Install' -or ($Msi -and [IO.File]::Exists($binding)))) {
        throw 'Select the game folder containing the installed Modernizer. Check the location of your Play Dominion Wars shortcut.'
    }
    if ($wizard.Installed) {
        $state = Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json
        if ($state.Destination -ne $path) { throw 'The saved installation points to a different folder. Select the original game folder.' }
    } elseif (-not $wizard.Existing -and (Test-Path -LiteralPath $path)) {
        $candidate = Join-Path $path 'Dominion Wars'
        if ([MessageBox]::Show($form,"This folder already exists. Create a new game folder inside it?`r`n`r`n$candidate",$form.Text,'YesNo','Question') -ne 'Yes') { return }
        $folder.Text = $candidate
        Open-SetupDestination
        return
    }
    if ($wizard.LoadedFolder -ne $path) {
        $wizard.LoadedFolder = $path
        switch ($Mode) {
            'Repair' { $repair.Checked = $true }
            'Remove' { $remove.Checked = $true }
            default { $repair.Checked = $true }
        }
    }
    if ($wizard.Installed -and $Msi) { Show-SetupReview }
    elseif ($wizard.Installed) { Show-SetupMaintenance }
    elseif ($wizard.Existing) { Show-SetupReview }
    else { Show-SetupMedia }
}
function Start-SetupInstallation {
    $request = Get-SetupRequest
    $wizard.Success = $false
    $wizard.Partial = $false
    if ($SetupExe -and $request.Action -in 'Install','Repair') {
        $request.Options.MaintenanceSetup = $SetupExe
    }
    $wizard.Operation = $request.Action
    $wizard.Token = [Threading.CancellationTokenSource]::new()
    $request.Options.CancellationToken = $wizard.Token.Token
    $details.Clear()
    $stage.Text = 'Checking files...'
    $elapsed.Text = ''
    Show-SetupPage Progress 'Please wait while Setup works' 'Reading a physical CD may take several minutes.'
    $cancel.Enabled = [bool]$request.Options.MediaPath
    try { Start-SetupWork $request.Action $request.Options }
    catch { $wizard.Token.Dispose(); $wizard.Token=$null; throw }
}
function Update-SetupProgress {
    $elapsed.Text = 'Elapsed time   ' + $wizard.Started.Elapsed.ToString('hh\:mm\:ss')
    $messages = $wizard.Worker.Streams.Information
    while ($wizard.MessageIndex -lt $messages.Count) {
        $line = $messages[$wizard.MessageIndex].MessageData.ToString()
        $wizard.MessageIndex++
        $details.AppendText($line + [Environment]::NewLine)
        if ($line -match 'updater will open|Installing and verifying compatibility') { $cancel.Enabled = $false }
        if ($line -match 'updater will open|Waiting for user interaction|Waiting for official updater') {
            $stage.Text = 'Action needed. Finish the official 1.04 patch wizard in its own window. Check the taskbar if it is behind Setup.'
        } elseif ($line -match 'No measurable byte progress') {
            $stage.Text = 'No new data for at least a minute. The drive may be retrying a read. Check the disc and see the details below.'
        } elseif ($line -match 'started\.|completed in|verifying|updater exited|shortcut| MiB|bytes of output|launcher artwork') {
            $stage.Text = $line
        }
        if ($line -match '\((\d+)%\)') {
            $bar.Style = 'Continuous'
            $bar.Value = [Math]::Min(100,[int]$Matches[1])
        } else { $bar.Style = 'Marquee' }
    }
}
function Complete-SetupWork {
    $worker = $wizard.Worker
    $action = $wizard.Action
    $timer.Stop()
    try {
        $output = $worker.EndInvoke($wizard.Pending)
        if ($worker.HadErrors) { throw $worker.Streams.Error[0] }
        if ($action -eq 'Discover') {
            $found = $output | Select-Object -Last 1
            if ($found.Media) { $drive.SelectedItem = $found.Media }
            if (-not $patch.Text) { $patch.Text = [string]$found.Patch }
            $mediaNote.Text = if (-not $found.Media) { 'Insert the original CD or mount your image, then click Rescan.' }
                elseif (-not $patch.Text) { 'Click Browse and select ds9dw1to4.exe. Setup will check the patch before copying files.' }
                else { 'Disc and patch found. Click Next to review the installation.' }
            return
        }
        if ($action -in 'CheckMedia','CheckPatch') { Show-SetupReview; return }
        $installed = Test-Path -LiteralPath (Join-Path $folder.Text '.dw-modernizer\state.json')
        if ($SetupExe -and $action -in 'Install','Repair') {
            $registration = $output | Select-Object -Last 1
            if (-not $installed -or $registration.MaintenanceRegistered -isnot [bool]) {
                throw 'Setup could not confirm Windows Apps registration. Check the setup log.'
            }
            if (-not $registration.MaintenanceRegistered) {
                $wizard.Partial = $true
                $result.Text = @(
                    "$action saved the game compatibility files, but Windows Apps registration failed."
                    'Repair and removal through Windows Settings may not work.'
                    'Check Windows Security > Protection history. If a file was blocked, leave it quarantined and do not run the game or Setup again pending review.'
                    ''
                    $folder.Text
                    $registration.LogPath
                ) -join [Environment]::NewLine
                Show-SetupPage Result "$action incomplete" 'Open the setup logs for details. Click Finish to close Setup.'
                return
            }
        }
        if ($installed -ne ($action -ne 'Uninstall') -or $details.Text -notmatch "$action completed successfully\.") {
            throw 'Setup could not confirm completion. Check the setup log before trying again.'
        }
        if ($Msi -and $installed -and ![IO.File]::Exists($binding)) {
            [IO.File]::WriteAllText($binding,$folder.Text)
        }
        $wizard.Success = $true
        if ($installed) {
            $state = Get-Content -LiteralPath (Join-Path $folder.Text '.dw-modernizer\state.json') -Raw | ConvertFrom-Json
            $message = if ($state.DesktopShortcut -and [IO.File]::Exists($state.DesktopShortcut) -and
                (Get-FileHash -LiteralPath $state.DesktopShortcut).Hash -eq $state.DesktopShortcutHash) {
                'Double-click Dominion Wars on your desktop to play.'
            } else { 'Open Play Dominion Wars.cmd in the folder below to start the game.' }
            $message += ' Run Setup again to repair or remove the Modernizer.'
            try { [IO.File]::WriteAllText($lastFolder,$folder.Text) }
            catch { $message += ' Select this folder manually next time.' }
        } else {
            $message = 'The Modernizer has been removed. Your game and saves are still in the folder below.'
        }
        if ($installed -and $SetupExe) {
            $message += ' You can also remove the Modernizer from Windows Settings > Apps.'
        }
        $result.Text = (@($message,'',$folder.Text,'') + @($worker.Streams.Warning | ForEach-Object { $_.Message })) -join [Environment]::NewLine
        Show-SetupPage Result 'Setup completed' 'Click Finish to close Setup.'
    } catch {
        $failure = $_.Exception.GetBaseException().Message
        if ($action -eq 'Discover') { $mediaNote.Text = "Detection failed. Check the drive and click Rescan. $failure"; return }
        if ($action -in 'CheckMedia','CheckPatch') {
            $mediaNote.Text = if ($action -eq 'CheckPatch' -or $failure.StartsWith('Official 1.04 patch')) {
                'Choose the full North American 1.01 to 1.04 patch (ds9dw1to4.exe). Please check the file and try again.'
            } else {
                'Setup could not verify the selected disc. Insert the original North American CD or mount its image, then click Rescan.'
            }
            return
        }
        $wizard.LoadedFolder = ''
        if ($action -eq 'Uninstall') {
            $wizard.Partial = $true
            $result.Text = @('Removal did not finish. Keep the game folder and its backups intact.', $folder.Text,'',$failure) -join [Environment]::NewLine
            Show-SetupPage Result 'Removal incomplete' 'Open the setup logs for details.'
            return
        }
        if ($wizard.Token.IsCancellationRequested) {
            $result.Text = 'Setup stopped. Click Back to try again, or Finish to exit.'
            Show-SetupPage Result 'Setup cancelled' 'The disc operation has ended.'
            return
        }
        $advice = switch -Regex ($failure) {
            'retail disc|cabinet|data[12]\.(cab|hdr)' { 'Check the North American CD or mounted image. If the disc is hard to read, try a mounted image of your own CD.'; break }
            '1\.01|patch|updater' { 'Use the full North American 1.04 patch and complete the separate updater wizard.'; break }
            'access.*denied|permission|read-only' { 'Choose a writable game folder and close any program using the game files.'; break }
            default { 'Close the game and check the selected folder. Setup logs contain details for troubleshooting.' }
        }
        $result.Text = @($advice,'','Click Back to try again. If Setup already copied the game, select the same folder to continue.',$folder.Text,'',$failure) -join [Environment]::NewLine
        Show-SetupPage Result 'Setup could not finish' 'Review the message below or open the setup logs.'
    } finally {
        $worker.Dispose()
        if ($wizard.Token) { $wizard.Token.Dispose(); $wizard.Token=$null }
        $wizard.Worker = $null
        if ($wizard.Page -eq 'Media') { $next.Enabled = $back.Enabled = $scan.Enabled = $true }
        $drive.Enabled = $pickPatch.Enabled = $patch.Enabled = $true
    }
}
$timer.Add_Tick({
    if (-not $wizard.Worker) { return }
    $done = $wizard.Pending.IsCompleted
    if ($wizard.Page -eq 'Progress') { Update-SetupProgress }
    if ($done) { Complete-SetupWork }
})
$browse.Add_Click({
    $dialog = [FolderBrowserDialog]::new()
    $dialog.Description = 'Select an existing game folder or a parent folder for a new installation.'
    $dialog.ShowNewFolderButton = $false
    try {
        if ($dialog.ShowDialog($form) -eq 'OK') {
            $folder.Text = $dialog.SelectedPath
            if (-not (Test-Path -LiteralPath (Join-Path $folder.Text 'ds9dw.exe')) -and
                -not (Test-Path -LiteralPath (Join-Path $folder.Text '.dw-modernizer\state.json'))) {
                $folder.Text = Join-Path $folder.Text 'Dominion Wars'
            }
        }
    } finally { $dialog.Dispose() }
})
$pickPatch.Add_Click({
    $dialog = [OpenFileDialog]::new()
    $dialog.Filter = 'Official 1.04 patch|ds9dw1to4.exe|Programs|*.exe'
    try { if ($dialog.ShowDialog($form) -eq 'OK') { $patch.Text = $dialog.FileName } }
    finally { $dialog.Dispose() }
})
$scan.Add_Click({ Show-SetupMedia })
$back.Add_Click({
    switch ($wizard.Page) {
        'Review' {
            if ($wizard.Installed -and $Msi) { Show-SetupFolder }
            elseif ($wizard.Installed) { Show-SetupMaintenance }
            elseif ($wizard.Existing) { Show-SetupFolder }
            else { Show-SetupMedia }
        }
        default { Show-SetupFolder }
    }
})
$next.Add_Click({
    try {
        switch ($wizard.Page) {
            'Folder' { Open-SetupDestination }
            'Media' {
                if ($drive.SelectedIndex -lt 0) { throw 'Select your CD/DVD drive or insert the disc and click Rescan.' }
                $patch.Text = $patch.Text.Trim().Trim('"')
                if (-not [IO.File]::Exists($patch.Text)) { throw 'Click Browse to select the official patch file ds9dw1to4.exe.' }
                $mediaNote.Text = 'Checking the disc and official patch...'
                $next.Enabled = $back.Enabled = $scan.Enabled = $drive.Enabled = $pickPatch.Enabled = $patch.Enabled = $false
                Start-SetupWork CheckMedia @{MediaPath=$drive.SelectedItem; PatchPath=$patch.Text}
            }
            'Maintenance' { Show-SetupReview }
            'Review' { Start-SetupInstallation }
            'Result' { $form.Close() }
        }
    } catch {
        if (-not $wizard.Worker -and $wizard.Page -in 'Progress','Media') { Show-SetupFolder }
        Show-SetupError $_.Exception.Message
    }
})
$cancel.Add_Click({
    if ($wizard.Page -ne 'Progress') { $form.Close(); return }
    if ([MessageBox]::Show($form,'Stop copying files and cancel setup?',$form.Text,'YesNo','Question','Button2') -eq 'Yes' -and
        $wizard.Page -eq 'Progress' -and $cancel.Enabled) {
        $wizard.Token.Cancel()
        $cancel.Enabled = $false
        $subtitle.Text = 'Cancelling. Waiting for the current disc operation to finish...'
    }
})
$form.Add_FormClosing({
    param($sender,$eventArgs)
    if ($wizard.Worker -and $wizard.Page -eq 'Progress') {
        $eventArgs.Cancel = $true
        if ($cancel.Enabled) { $cancel.PerformClick() }
        else { Show-SetupError 'Please let Setup finish the active operation. If the official updater is open, close its window to cancel patching.' }
    }
})
if (!$Msi -and -not $PSBoundParameters.ContainsKey('Destination') -and [IO.File]::Exists($lastFolder)) {
    try {
        $remembered = [IO.File]::ReadAllText($lastFolder)
        if ($remembered -match '^[A-Za-z]:\\' -and [IO.File]::Exists((Join-Path $remembered 'ds9dw.exe'))) { $folder.Text = $remembered }
    } catch { $folder.Text = $Destination }
}
Show-SetupFolder
if ($VerifyOnly) {
    if (-not $form.Handle -or -not [IO.File]::Exists($engine)) { throw 'Wizard initialization failed.' }
    $form.Dispose()
    $timer.Dispose()
    return
}
if ($MyInvocation.InvocationName -ne '.') {
    $guard = [Threading.Mutex]::new($false,'Local\DominionWarsModernizer.Setup')
    try {
        try { $owned = $guard.WaitOne(0) } catch [Threading.AbandonedMutexException] { $owned=$true }
        if ($owned) {
            if ($Msi -and [IO.File]::Exists($binding)) {
                $folder.ReadOnly=$true
                $browse.Enabled=$false
                try { Open-SetupDestination } catch { Show-SetupError $_.Exception.Message; exit 2 }
            } elseif ($Mode -ne 'Install' -and $PSBoundParameters.ContainsKey('Destination')) {
                try { Open-SetupDestination; Show-SetupReview }
                catch { Show-SetupError $_.Exception.Message; Show-SetupFolder }
            }
            $null = $form.ShowDialog()
            if ($wizard.Partial -or ($Msi -and !$wizard.Success)) { exit 2 }
        }
        else { Show-SetupError 'Setup is already open. Select its window on the taskbar.'; if($Msi){exit 2} }
    } finally {
        if ($owned) { $guard.ReleaseMutex() }
        $guard.Dispose()
        $timer.Dispose()
        $form.Dispose()
        if ($CleanupOnExit -and (Split-Path $PSScriptRoot -Leaf) -match '^DWSetup-[a-f0-9]{32}$' -and
            (Split-Path $PSScriptRoot -Parent) -eq [IO.Path]::GetTempPath().TrimEnd('\')) {
            try { [IO.Directory]::Delete($PSScriptRoot,$true) } catch {}
        }
    }
}
