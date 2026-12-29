using System;
using System.IO;
using System.Diagnostics;
using System.Windows.Forms;
class WindowHost {
    [STAThread]
    static int Main(string[] args) {
        try {
            string root=AppDomain.CurrentDomain.BaseDirectory;
            string mode=args.Length==0 ? "Play" : args[0];
            string script;
            switch(mode) {
                case "Play": script="Launcher.ps1"; break;
                case "Install": case "Repair": case "Remove": script="Setup.ps1"; break;
                default: return 1;
            }
            var command=new ProcessStartInfo {
                FileName=Path.Combine(Environment.SystemDirectory,@"WindowsPowerShell\v1.0\powershell.exe"),
                WorkingDirectory=root, UseShellExecute=false, CreateNoWindow=true,
                Arguments="-NoLogo -NoProfile -STA -ExecutionPolicy RemoteSigned -File \""+
                    Path.Combine(root,script)+"\""+(mode=="Play"?"":" -Msi -Mode "+mode)
            };
            using(var child=Process.Start(command)) {
                child.WaitForExit();
                if(child.ExitCode==0 || child.ExitCode==2) return child.ExitCode;
                throw new Exception("Windows PowerShell returned "+child.ExitCode+". Check the setup logs and your Windows script policy.");
            }
        } catch(Exception error) {
            MessageBox.Show(error.Message,"Dominion Wars Modernizer",MessageBoxButtons.OK,MessageBoxIcon.Error);
            return 1;
        }
    }
}
