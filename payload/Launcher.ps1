using namespace System.Windows.Forms
using namespace System.Drawing
param([switch]$ShowLauncher,[int]$BackgroundId=53)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Application]::EnableVisualStyles()
. (Join-Path $PSScriptRoot 'LauncherSettings.ps1')
$gameRoot=$PSScriptRoot
$logDir=Join-Path $gameRoot '.dw-launcher'
$settingsFile=Join-Path $logDir 'settings.json'
$session=@{Child=$null; Diagnostic=$false; Invalid=$false; Auto=$false}
try { $prefs=Read-PlayerSettings $settingsFile }
catch { $prefs=New-PlayerSettings; $session.Invalid=$true }
$forceShow=$ShowLauncher -or ([Control]::ModifierKeys -band [Keys]::Shift)
# V2 presentation only. Optional local artwork never changes the launch profile.
Add-Type -ReferencedAssemblies System.Drawing,System.Windows.Forms -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.Windows.Forms;
using System.IO;
public class FleetWindow : Form {
    readonly PrivateFontCollection fonts=new PrivateFontCollection();
    public Font Heading(float size) {
        if(fonts.Families.Length>0) return new Font(fonts.Families[0],size,FontStyle.Bold,GraphicsUnit.Pixel);
        return new Font("Arial",size*.82f,FontStyle.Bold,GraphicsUnit.Pixel);
    }
    Bitmap hero,title;
    static Bitmap LoadArt(string root,string name) {
        try { using(var source=Image.FromFile(Path.Combine(root,name))) return new Bitmap(source); }
        catch {
            try { using(var source=Image.FromFile(Path.Combine(root,".dw-modernizer","intro",name))) return new Bitmap(source); }
            catch { return null; }
        }
    }
    // Title origin in the 1000x626 design grid; alignment is the fraction of
    // excess image cropped from the left/top. Shade is peak black opacity.
    struct Composition {
        public readonly float X,Y,Zoom,AlignX,AlignY,Scale;
        public readonly int Shade;
        public Composition(float x,float y,float zoom,float ax,float ay,int shade,float scale=1f){
            X=x; Y=y; Zoom=zoom; AlignX=ax; AlignY=ay; Shade=shade; Scale=scale;
        }
    }
    static Composition LayoutFor(int id){
        switch(id){
            case 2:  return new Composition(500,48,1f,.5f,.55f,0);
            case 24: return new Composition(35,42,1.14f,0f,0f,60,.95f);
            case 25: return new Composition(500,43,1f,.5f,0f,20);
            case 32: return new Composition(35,269,1.18f,0f,.96f,55,.94f);
            case 36: return new Composition(35,42,1.12f,0f,0f,40,.95f);
            case 43: return new Composition(500,45,1.03f,1f,.15f,64);
            case 55: return new Composition(35,259,1.10f,0f,.85f,18,.97f);
            case 82: return new Composition(35,42,1f,.5f,0f,56);
            case 88: return new Composition(35,45,1f,.5f,.08f,0);
            case 90: return new Composition(528,268,1.14f,1f,1f,70,.94f);
            case 93: return new Composition(500,48,1.07f,1f,.5f,32);
            case 53:
            default: return new Composition(500,48,1f,.5f,.5f,0);
        }
    }
    readonly Composition layout;
    public FleetWindow(string root,int id) {
        DoubleBuffered=true;
        try { fonts.AddFontFile(Path.Combine(root,".dw-heading.ttf")); } catch {}
        hero=LoadArt(root,".dw-background-"+id.ToString("000")+".png");
        if(hero==null){
            id=53;
            hero=LoadArt(root,".dw-background-053.png") ?? LoadArt(root,".dw-background.png") ?? LoadArt(root,".dw-hero.png");
        }
        layout=LayoutFor(id);
        title=LoadArt(root,".dw-title.png") ?? LoadArt(root,".dw-title.bmp");
        BackColor=Color.FromArgb(24,27,37);
    }
    protected override void Dispose(bool disposing) {
        if(disposing){if(hero!=null)hero.Dispose(); if(title!=null)title.Dispose(); fonts.Dispose();}
        base.Dispose(disposing);
    }
    public static void Bar(Graphics g,Rectangle r,string a,string b){
        using(var brush=new LinearGradientBrush(r,ColorTranslator.FromHtml("#"+a),ColorTranslator.FromHtml("#"+b),90f))
            g.FillRectangle(brush,r);
    }
    public static void Caption(Graphics g,string text,Font f,Color color,Rectangle box){
        using(var fmt=new StringFormat {Alignment=StringAlignment.Center,LineAlignment=StringAlignment.Center,FormatFlags=StringFormatFlags.NoWrap})
        using(var ink=new SolidBrush(color)){
            g.TextRenderingHint=TextRenderingHint.AntiAliasGridFit;
            g.DrawString(text,f,ink,box,fmt);
        }
    }
    protected override void OnPaint(PaintEventArgs e){
        base.OnPaint(e);
        var g=e.Graphics;
        g.ScaleTransform(ClientSize.Width/1000f,ClientSize.Height/626f);
        Bar(g,new Rectangle(0,0,1000,626),"596070","101116");
        Bar(g,new Rectangle(5,5,990,616),"071f29","000008");
        g.InterpolationMode=InterpolationMode.HighQualityBicubic;
        var scene=g.Save();
        g.SetClip(new Rectangle(6,6,988,398),CombineMode.Intersect);
        if(hero!=null){
            float scale=Math.Max(988f/hero.Width,398f/hero.Height)*layout.Zoom;
            float w=hero.Width*scale,h=hero.Height*scale;
            g.DrawImage(hero,6+(988-w)*layout.AlignX,6+(398-h)*layout.AlignY,w,h);
        }
        g.TranslateTransform(layout.X,layout.Y);
        g.ScaleTransform(layout.Scale,layout.Scale);
        g.TranslateTransform(-500,-48);
        DrawTitle(g);
        g.Restore(scene);
        DrawConsole(g);
    }
    void DrawTitle(Graphics g){
        if(layout.Shade>0){
            using(var path=new GraphicsPath()){
                path.AddEllipse(375,-48,715,288);
                using(var shade=new PathGradientBrush(path)){
                    shade.CenterColor=Color.FromArgb(layout.Shade,0,0,0);
                    shade.SurroundColors=new[]{Color.FromArgb(0,0,0,0)};
                    shade.FocusScales=new PointF(.54f,.36f);
                    g.FillPath(shade,path);
                }
            }
        }
        if(title!=null){
            var dest=new Rectangle(500,48,465,67);
            if(title.Width==800 && title.Height==600){
                // Display the original title-card lettering as a lightened overlay.
                using(var attr=new System.Drawing.Imaging.ImageAttributes()){
                    var m=new System.Drawing.Imaging.ColorMatrix();
                    m.Matrix00=1.7f;m.Matrix11=1.75f;m.Matrix22=1.45f;
                    m.Matrix40=.35f;m.Matrix41=.35f;m.Matrix42=.35f;
                    m.Matrix33=0;m.Matrix03=1.5f;m.Matrix13=1.5f;m.Matrix43=-.08f;
                    attr.SetColorMatrix(m);
                    g.DrawImage(title,dest,56,421,695,100,GraphicsUnit.Pixel,attr);
                }
            } else {
                float k=Math.Min(470f/title.Width,96f/title.Height);
                g.DrawImage(title,733-title.Width*k/2,76-title.Height*k/2,title.Width*k,title.Height*k);
            }
        } else {
            using(var f=Heading(19)) Caption(g,"STAR TREK  :  DEEP SPACE NINE",f,Color.Silver,new Rectangle(500,38,465,25));
            using(var f=Heading(48)) Caption(g,"DOMINION WARS",f,Color.WhiteSmoke,new Rectangle(500,57,465,59));
        }
        g.DrawLine(Pens.Goldenrod,524,139,638,139);g.DrawLine(Pens.Goldenrod,827,139,940,139);
        using(var f=Heading(19))Caption(g,"M O D E R N I Z E R",f,Color.FromArgb(255,196,109),new Rectangle(639,121,188,34));
    }
    void DrawConsole(Graphics g){
        Bar(g,new Rectangle(6,404,988,216),"303342","161720");
        using(var p=new Pen(Color.FromArgb(11,130,144,176)))
            for(int j=419;j<620;j+=3)g.DrawLine(p,6,j,993,j);
        Bar(g,new Rectangle(6,404,988,3),"FFCC70","B0611C");
        Bar(g,new Rectangle(6,408,988,7),"777A87","090A10");
        using(var f=Heading(15))Caption(g,"R E N D E R I N G   M O D E",f,Color.FromArgb(247,184,99),new Rectangle(28,427,182,23));
        g.DrawLine(Pens.SlateGray,211,439,669,439);
        g.DrawLine(Pens.SlateGray,37,557,962,557);
    }
    public static void PaintKey(object sender,PaintEventArgs e){
        Control c=(Control)sender;
        var g=e.Graphics;
        bool mode=c is RadioButton, on=mode && ((RadioButton)c).Checked, play=c.Name=="Play";
        bool over=c.Enabled && c.ClientRectangle.Contains(c.PointToClient(Cursor.Position));
        int w=c.Width,h=c.Height;
        var edge=on?"FFBD55":play?"FFCE79":over?"99B8D9":"71798A";
        g.Clear(Color.FromArgb(15,16,22));
        Bar(g,new Rectangle(2,2,w-4,h-4),edge,play?"A66829":on?"9A612D":"353748");
        int b=play?6:4;
        Bar(g,new Rectangle(b,b,w-b*2,h/2-b),play?"FFF1BB":on?"865737":"576079",play?"F4BC5F":on?"392417":"323849");
        Bar(g,new Rectangle(b,h/2,w-b*2,h-h/2-b),play?"CC8226":on?"251914":"1A1C26",play?"FFC76B":on?"583723":"393F52");
        if(!c.Enabled)using(var dim=new SolidBrush(Color.FromArgb(150,20,20,22)))g.FillRectangle(dim,c.ClientRectangle);
        if(over)using(var brush=new SolidBrush(Color.FromArgb(Control.MouseButtons==MouseButtons.Left?55:22,Color.White)))g.FillRectangle(brush,c.ClientRectangle);
        if(mode){
            int x=w/5,y=h/2;
            if(on)for(int r=14;r>4;r--)using(var brush=new SolidBrush(Color.FromArgb(23,255,170,23)))g.FillEllipse(brush,x-r,y-r,r*2,r*2);
            g.FillEllipse(on?Brushes.LemonChiffon:Brushes.Black,x-4,y-4,8,8);
        }
        var rect=new Rectangle(mode?10:0,0,w,h);
        var color=play?Color.FromArgb(44,24,10):on?Color.FromArgb(255,212,135):Color.FromArgb(206,217,232);
        rect.Offset(1,2); Caption(g,c.Text,c.Font,play?Color.Wheat:Color.Black,rect);
        rect.Offset(-1,-2); Caption(g,c.Text,c.Font,c.Enabled?color:Color.Gray,rect);
        if(c.Focused && !over)ControlPaint.DrawFocusRectangle(g,new Rectangle(6,6,w-12,h-12),Color.White,Color.Black);
    }
}
'@
if(!$PSBoundParameters.ContainsKey('BackgroundId') -and ($forceShow -or !$prefs.SkipLauncher)){
    $intro=Join-Path $gameRoot '.dw-modernizer\intro'
    if([IO.File]::Exists((Join-Path $intro '.dw-background-053.png'))){
        $marker=Join-Path $intro 'previous.txt'
        try {
            if([IO.File]::Exists($marker)){
                $last=[IO.File]::ReadAllText($marker)
                $BackgroundId=2,24,25,32,36,43,53,55,82,88,90,93 | Where-Object { "$_" -ne $last } | Get-Random
            }
            [IO.File]::WriteAllText($marker,[string]$BackgroundId)
        } catch { $BackgroundId=53 }
    }
}
$form=[FleetWindow]::new($gameRoot,$BackgroundId)
$form.Text='Dominion Wars Modernizer'
$form.StartPosition='CenterScreen'
$form.FormBorderStyle='FixedSingle'
$form.MaximizeBox=$false
$form.AutoScaleMode='None'
$area=[Screen]::PrimaryScreen.WorkingArea
$scale=[Math]::Min(1.0,[Math]::Min(($area.Width-24)/1000,($area.Height-55)/626))
$form.ClientSize=[Size]::new(1000*$scale,626*$scale)
$gold=[Color]::FromArgb(255,201,106)
$steel=[Color]::FromArgb(200,210,227)
function Make($kind,$caption,$x,$y,$w,$h,$size=15,$parent=$form){
    $c=New-Object ("System.Windows.Forms."+$kind)
    $c.SetBounds($x*$scale,$y*$scale,$w*$scale,$h*$scale)
    $c.ForeColor=$steel
    $c.Text=$caption
    $c.Font=[Font]::new('Segoe UI',[single]($size*$scale),[FontStyle]::Regular,[GraphicsUnit]::Pixel)
    if($kind -in 'RadioButton','Button'){
        if($kind -eq 'RadioButton'){$c.Appearance='Button'}
        $c.Font=$form.Heading($size*$scale)
        $c.FlatStyle='Flat'
        $c.FlatAppearance.BorderSize=0
        $c.Cursor=[Cursors]::Hand
        $c.Add_Paint({param($s,$e) [FleetWindow]::PaintKey($s,$e)})
    } elseif($kind -eq 'ComboBox'){
        $c.DropDownStyle='DropDownList'; $c.ForeColor=[Color]::Black
    } else { $c.BackColor=[Color]::Transparent }
    $parent.Controls.Add($c)
    return $c
}
$modes=@()
foreach($name in 'CLASSIC','ENHANCED','NATIVE'){
    $modes+=Make RadioButton $name (37+213*$modes.Count) 457 207 51 19
}
$modes[1].Enabled=$false
$modes[1].TabStop=$false
$modes[1].Cursor=[Cursors]::Default
$modes[1].AccessibleDescription='Enhanced is unavailable due to cursor and Alt+Tab problems.'
$play=Make Button 'P L A Y' 696 451 268 84 36
$play.Name='Play'
$form.AcceptButton=$play
$description=Make Label '' 37 513 642 42 15
$status=Make Label '' 37 513 642 42 15
$status.ForeColor=$gold
$status.Add_TextChanged({$status.Visible=!!$status.Text; $description.Visible=!$status.Text})
$status.Visible=$false
$status.BringToFront()
$options=Make Button 'SETTINGS' 37 572 123 37
$diag=Make Button 'DIAGNOSTICS' 171 572 123 37
$about=Make Button 'ABOUT' 305 572 123 37
$quit=Make Button 'EXIT' 439 572 123 37
$quit.Add_Click({$form.Close()})
$skip=Make CheckBox 'Skip launcher next time' 578 564 240 28 16
$skip.ForeColor=[Color]::Wheat
$tip=Make Label 'Hold Shift at startup to show it again.' 575 592 263 23 13
$version=Make Label 'MODERNIZER  0.9.0-ALPHA' 827 582 160 25 12
$version.Font=$form.Heading(13*$scale)
function New-Dialog($title){
    $d=[Form]::new()
    $d.Text=$title
    $d.ClientSize=[Size]::new(490*$scale,308*$scale)
    $d.FormBorderStyle='FixedDialog'
    $d.StartPosition='CenterParent'
    $d.MaximizeBox=$d.MinimizeBox=$d.ShowInTaskbar=$false
    $d.BackColor=$form.BackColor
    return $d
}
$panel=New-Dialog 'Dominion Wars | Settings'
$heading=Make Label '' 22 17 450 35 17 $panel
$heading.ForeColor=$gold
$graphics=Make ComboBox '' 180 58 281 30 15 $panel
$graphics.Items.AddRange(@('Automatic','Windows Direct3D 9','Direct3D 9 on 12'))
$refresh=Make ComboBox '' 180 99 281 30 15 $panel
$refresh.Items.AddRange(@('Match desktop','Prefer 60 Hz'))
$visual=Make ComboBox '' 180 140 281 30 15 $panel
$visual.Items.AddRange(@('Enhanced 3D (2x)','Sharper','Resource-saving'))
$null=Make Label 'Graphics' 23 59 150 29 15 $panel
$null=Make Label 'Refresh rate' 23 100 150 29 15 $panel
$null=Make Label 'Enhancement' 23 141 150 29 15 $panel
$focus=Make CheckBox 'Alt+Tab and screenshots (Classic)' 25 180 428 30 15 $panel
$hint=Make Label '' 22 215 450 36 13 $panel
$defaults=Make Button 'RESTORE DEFAULTS' 22 256 170 36 15 $panel
$cancel=Make Button 'CANCEL' 240 256 105 36 15 $panel
$save=Make Button 'SAVE' 356 256 105 36 15 $panel
$cancel.DialogResult='Cancel'
$panel.CancelButton=$cancel
$panel.AcceptButton=$save
$options.Add_Click({
    $prior=Get-Choices
    $invalid=$session.Invalid
    $hint.Text=if($modes[2].Checked){'Native uses fixed graphics settings and the current desktop.'}else{'Restore defaults resets all modes, including Skip launcher.'}
    if($panel.ShowDialog($form) -ne 'OK'){
        $session.Invalid=$invalid
        Set-Choices $prior
    }
})
$info=New-Dialog 'About Dominion Wars Modernizer'
$brand=Make Label 'DOMINION WARS   /   MODERNIZER' 24 21 450 40 20 $info
$brand.ForeColor=$gold
$null=Make Label "0.9.0-alpha     |     North American 1.04`n`nUnofficial compatibility launcher for the original game.`nClassic uses the 0.8 compatibility profile. Enhanced is`ndisabled. Native is experimental and runs in a separate`nfolder. Back up saves before testing." 24 68 450 151 15 $info
$github=Make LinkLabel 'Project on GitHub' 24 249 230 33 15 $info
$github.LinkColor=$steel
$github.Add_LinkClicked({ Start-Process 'https://github.com/AsusFarstrider/dominion-wars-modern' })
$close=Make Button 'CLOSE' 342 242 120 39 15 $info
$close.DialogResult='OK'
$info.CancelButton=$close
$about.Add_Click({$null=$info.ShowDialog($form)})
$backends=@('Auto','Native','D3D9On12')
$presets=@('Enhanced3D','Sharper','ResourceSaving')
function Update-Mode {
    $native=$modes[2].Checked
    $heading.Text=if($native){'Settings   /   Native'}else{'Settings   /   Classic'}
    $graphics.Enabled=$refresh.Enabled=!$native
    $visual.Enabled=$false
    $focus.Enabled=!$native
    $focus.Checked=$focus.Enabled -and $session.Focus
    $description.Text=if($native){
        'Experimental widescreen: 1080p or 1440p, Direct3D 12 and 550 MB. Menus may be misplaced. Separate saves in .dw-native.'
    } else {
        'Original graphics with modern Windows fixes. Temporarily switches to 1280 x 960.'
    }
    $play.Enabled=!$native -or [IO.File]::Exists((Join-Path $gameRoot 'Launch-Native.ps1'))
    $diag.Enabled=$play.Enabled
    $save.Enabled=$play.Enabled
    $status.Text=if(!$play.Enabled){'Native rendering is not included in this development build.'}
        elseif($session.Invalid){'Preferences could not be read. Defaults loaded; Save will keep a backup.'}
        else{''}
}
function Set-Choices($value){
    $session.Focus=$value.Focus -eq 'Auto'
    $graphics.SelectedIndex=[array]::IndexOf($backends,[string]$value.Graphics)
    $refresh.SelectedIndex=[int]($value.Refresh -eq 60)
    $visual.SelectedIndex=[array]::IndexOf($presets,[string]$value.EnhancedPreset)
    $blocked=$value.RenderMode -eq 'Enhanced'
    $skip.Checked=$value.SkipLauncher -and !$blocked
    if($value.RenderMode -eq 'Native'){$modes[2].Checked=$true}else{$modes[0].Checked=$true}
    Update-Mode
    if($blocked){$status.Text='Enhanced is disabled due to cursor and Alt+Tab problems. Classic selected. Choose Save or Play to keep this change.'}
}
function Get-Choices {
    $v=New-PlayerSettings
    if($modes[2].Checked){$v.RenderMode='Native'}
    $v.Graphics=$backends[$graphics.SelectedIndex]
    $v.Refresh=@(0,60)[$refresh.SelectedIndex]
    $v.EnhancedPreset=$presets[$visual.SelectedIndex]
    if (!$session.Focus) { $v.Focus='Baseline' }
    $v.SkipLauncher=$skip.Checked
    return $v
}
$timer=[Timer]::new()
$timer.Interval=300
function Save-Choices {
    if($session.Invalid) { throw 'Use Restore defaults first. Your unreadable settings will be backed up.' }
    Save-PlayerSettings $settingsFile (Get-Choices)
    $status.Text='Preferences saved.'
}
function Start-Player([bool]$diagnostic){
    try {
        $selection=Get-Choices
        $cmd=@(Get-PlayerCommand $selection $diagnostic)
        $path=Join-Path $gameRoot $cmd[0]
        if (![IO.File]::Exists($path)) { throw 'This mode is unavailable. Select Classic or run Repair.' }
        if (!$diagnostic -and !$session.Invalid -and !$session.Auto) { Save-Choices }
        $start=[Diagnostics.ProcessStartInfo]::new()
        $start.FileName=Join-Path $PSHOME 'powershell.exe'
        $start.UseShellExecute=$false
        $start.CreateNoWindow=$true
        $start.WorkingDirectory=$gameRoot
        $start.Arguments='-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "'+$path+'" '+(($cmd | Select-Object -Skip 1) -join ' ')
        $session.Diagnostic=$diagnostic
        $session.Child=[Diagnostics.Process]::Start($start)
        $status.Text=if($diagnostic){'Collecting diagnostics...'}else{'Starting '+$selection.RenderMode+'...'}
        $form.Enabled=$false
        if(!$diagnostic){ $form.WindowState='Minimized' }
        $timer.Start()
    } catch { $status.Text=$_.Exception.Message; $form.Opacity=1; $form.ShowInTaskbar=$true }
}
$timer.Add_Tick({
    if (!$session.Child.HasExited) { return }
    $timer.Stop()
    $code=$session.Child.ExitCode
    $session.Child.Dispose()
    $session.Child=$null
    if (!$code -and !$session.Diagnostic) { $form.Close(); return }
    $form.Enabled=$true
    $form.ShowInTaskbar=$true
    $form.Opacity=1
    $form.WindowState='Normal'
    $form.Activate()
    $session.Auto=$false
    if ($code) {
        $skip.Checked=$false
        $status.Text="Session ended with code $code. Try Classic or review the logs in .dw-launcher."
        $file=Join-Path $logDir 'launcher.log'
        if ([IO.File]::Exists($file)) {
            $errorLine=Get-Content -LiteralPath $file -Tail 12 | Where-Object {$_ -match 'ERROR:'} | Select-Object -Last 1
            if ($errorLine) { $status.Text=$errorLine -replace '^.*ERROR: ','' }
        }
    } else {
        $status.Text='Diagnostics complete. Review diagnostics.json before sharing.'
        try { Invoke-Item -LiteralPath $logDir } catch { $status.Text=$logDir }
    }
})
$focus.Add_Click({ $session.Focus=$focus.Checked })
foreach ($b in $modes) { $b.Add_CheckedChanged({if($this.Checked){Update-Mode}}) }
$defaults.Add_Click({$session.Invalid=$false; Set-Choices (New-PlayerSettings); $hint.Text='Classic selected. Save to keep defaults or Cancel to undo.'})
$save.Add_Click({try {Save-Choices; $panel.DialogResult='OK'} catch {$hint.Text=$_.Exception.Message}})
$skip.Add_Click({try {Save-Choices} catch {$skip.Checked=!$skip.Checked; $status.Text=$_.Exception.Message}})
$diag.Add_Click({Start-Player $true})
$play.Add_Click({Start-Player $false})
$form.Add_FormClosing({param($sender,$eventArgs) if($session.Child){$eventArgs.Cancel=$true}})
Set-Choices $prefs
if ($MyInvocation.InvocationName -ne '.') {
    if($skip.Checked -and !$forceShow -and $play.Enabled) {
        $form.Opacity=0; $form.ShowInTaskbar=$false
        $form.Add_Shown({$session.Auto=$true; Start-Player $false})
    }
    try { $null=$form.ShowDialog() }
    finally { $timer.Dispose(); $panel.Dispose(); $info.Dispose(); $form.Dispose() }
}
