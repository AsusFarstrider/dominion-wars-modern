using System;
using System.IO;
using System.IO.Compression;
using System.Diagnostics;
using System.Reflection;
using System.Security.Cryptography;
using System.Windows.Forms;

[assembly: AssemblyTitle("Dominion Wars Modernizer Setup")]
[assembly: AssemblyProduct("Dominion Wars Modernizer")]
[assembly: AssemblyVersion("0.9.0.0")]
internal static class SetupHost {
    [STAThread]
    static int Main(string[] args) {
        bool check = args.Length == 1 && args[0] == "/verify";
        string root = Path.Combine(Path.GetTempPath(), "DWSetup-" + Guid.NewGuid().ToString("N"));
        bool transferred = false;
        try {
            string exe = Application.ExecutablePath;
            string folder = Path.GetDirectoryName(exe);
            bool maintenance = args.Length == 1 && (args[0] == "/remove" || args[0] == "/repair");
            if (!check && args.Length != 0 && !maintenance) throw new ArgumentException("Run Setup without arguments.");
            if (maintenance && !String.Equals(Path.GetFileName(folder), ".dw-modernizer", StringComparison.OrdinalIgnoreCase))
                throw new ArgumentException("Run Setup directly and choose your game folder.");
            var assembly = Assembly.GetExecutingAssembly();
            using (var data = assembly.GetManifestResourceStream("package"))
            using (var hash = SHA256.Create())
            using (var reader = new StreamReader(assembly.GetManifestResourceStream("digest"))) {
                if (BitConverter.ToString(hash.ComputeHash(data)).Replace("-", "") != reader.ReadToEnd().Trim())
                    throw new InvalidDataException("Setup is damaged. Download a fresh copy.");
                data.Position = 0;
                Directory.CreateDirectory(root);
                using (var zip = new ZipArchive(data, ZipArchiveMode.Read)) {
                    foreach (var entry in zip.Entries) {
                        // Preserve the legacy setup host's flat temporary directory.
                        string name = entry.FullName;
                        if (name.StartsWith("installer/", StringComparison.Ordinal)) name = name.Substring("installer/".Length);
                        else if (name.StartsWith("src/payload/", StringComparison.Ordinal)) name = name.Substring("src/".Length);
                        string path = Path.GetFullPath(Path.Combine(root, name));
                        if (!path.StartsWith(root + "\\", StringComparison.OrdinalIgnoreCase) || entry.FullName.Contains(":"))
                            throw new InvalidDataException("Unexpected package path.");
                        Directory.CreateDirectory(Path.GetDirectoryName(path));
                        entry.ExtractToFile(path);
                    }
                }
            }
            var start = new ProcessStartInfo {
                FileName = Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe"),
                WorkingDirectory = root, UseShellExecute = false, CreateNoWindow = true,
                Arguments = "-NoLogo -NoProfile -NonInteractive -STA -ExecutionPolicy Bypass -File \"" +
                    Path.Combine(root, "Setup.ps1") + "\" -SetupExe \"" + exe + "\""
            };
            if (maintenance) start.Arguments += " -Mode " + (args[0] == "/remove" ? "Remove" : "Repair") +
                " -Destination \"" + Path.GetDirectoryName(folder) + "\"";
            if (check) start.Arguments += " -VerifyOnly";
            // Release the installed EXE before the wizard can remove its directory.
            bool cached = String.Equals(Path.GetFileName(folder), ".dw-modernizer", StringComparison.OrdinalIgnoreCase);
            if (cached && !check) {
                start.WorkingDirectory = Path.GetTempPath();
                start.Arguments += " -CleanupOnExit";
            }
            using (var child = Process.Start(start)) {
                // The installed host must exit before it can be removed.
                // ERROR_IO_PENDING means handoff, never completed maintenance.
                if (cached && !check) { transferred = true; return 997; }
                child.WaitForExit();
                // The wizard already explained the partial installation.
                if (child.ExitCode == 2) return 2;
                if (child.ExitCode != 0) throw new Exception("The setup wizard could not run. Check Windows PowerShell and your security software.");
            }
            return 0;
        } catch (Exception e) {
            if (!check) MessageBox.Show(e.Message, "Dominion Wars Modernizer Setup", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        } finally {
            try { if (!transferred && Directory.Exists(root)) Directory.Delete(root, true); } catch (IOException) {} catch (UnauthorizedAccessException) {}
        }
    }
}
