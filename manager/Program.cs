using Microsoft.Win32;
using System.Diagnostics;
using System.IO.Compression;
using System.Reflection;
using System.Text;
using System.Text.RegularExpressions;

namespace SilksongGreekManager;

internal static class Program
{
    [STAThread]
    static void Main()
    {
        ApplicationConfiguration.Initialize();
        Application.Run(new ManagerForm());
    }
}

internal sealed class ManagerForm : Form
{
    private readonly Color bg = Color.FromArgb(18, 20, 29);
    private readonly Color panel = Color.FromArgb(22, 29, 44);
    private readonly Color muted = Color.FromArgb(157, 165, 185);
    private readonly TextBox gamePath = new() { ReadOnly = true, BorderStyle = BorderStyle.FixedSingle };
    private readonly Label status = new() { AutoSize = true, Font = new Font("Segoe UI Semibold", 10F) };
    private readonly TextBox log = new() { Multiline = true, ReadOnly = true, ScrollBars = ScrollBars.Vertical, WordWrap = true };
    private readonly ProgressBar progress = new() { Style = ProgressBarStyle.Marquee, Visible = false, MarqueeAnimationSpeed = 25 };
    private readonly Button install = new() { Text = "Install Greek", BackColor = Color.FromArgb(45, 145, 105) };
    private readonly Button uninstall = new() { Text = "Uninstall", BackColor = Color.FromArgb(150, 67, 77) };
    private readonly Button reinstall = new() { Text = "Reinstall", BackColor = Color.FromArgb(67, 91, 145) };
    private readonly Button browse = new() { Text = "Browse…" };
    private readonly string appData = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "SilksongGreekManager");
    private bool busy;

    public ManagerForm()
    {
        Text = "Silksong Greek Manager";
        MinimumSize = new Size(760, 650);
        Size = new Size(900, 730);
        StartPosition = FormStartPosition.CenterScreen;
        BackColor = bg;
        ForeColor = Color.White;
        Font = new Font("Segoe UI", 9.5F);
        LoadWallpaper();
        BuildUi();
        gamePath.Text = FindGameDirectory() ?? "";
        RefreshStatus();
        AppendLog("Silksong Greek Manager 0.2.0 ready.");
        AppendLog("Select your game folder if automatic Steam detection did not find it.");
    }

    private void BuildUi()
    {
        var root = new TableLayoutPanel { Dock = DockStyle.Fill, Padding = new Padding(24), ColumnCount = 1, RowCount = 6, BackColor = Color.Transparent };
        root.RowStyles.Add(new RowStyle(SizeType.Absolute, 88));
        root.RowStyles.Add(new RowStyle(SizeType.Absolute, 112));
        root.RowStyles.Add(new RowStyle(SizeType.Absolute, 88));
        root.RowStyles.Add(new RowStyle(SizeType.Absolute, 76));
        root.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
        root.RowStyles.Add(new RowStyle(SizeType.Absolute, 54));
        Controls.Add(root);

        var header = new Panel { Dock = DockStyle.Fill, BackColor = Color.Transparent };
        var title = new Label { Text = "SILKSONG", Font = new Font("Segoe UI Black", 25F), ForeColor = Color.FromArgb(248, 235, 211), AutoSize = true, Location = new Point(0, 0) };
        var subtitle = new Label { Text = "GREEK LANGUAGE MANAGER", Font = new Font("Segoe UI Semibold", 9F), ForeColor = Color.FromArgb(210, 177, 119), AutoSize = true, Location = new Point(3, 48) };
        var version = new Label { Text = "v0.2.0", ForeColor = muted, AutoSize = true, Anchor = AnchorStyles.Top | AnchorStyles.Right };
        header.Controls.AddRange(new Control[] { title, subtitle, version });
        header.Resize += (_, _) => version.Location = new Point(header.ClientSize.Width - version.Width, 12);
        root.Controls.Add(header, 0, 0);

        var gameCard = Card();
        gameCard.Padding = new Padding(16);
        var gameTitle = new Label { Text = "GAME DIRECTORY", ForeColor = muted, Font = new Font("Segoe UI Semibold", 8.5F), AutoSize = true, Dock = DockStyle.Top };
        var pathRow = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 2, RowCount = 1, Padding = new Padding(0, 10, 0, 0) };
        pathRow.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        pathRow.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 110));
        gamePath.Dock = DockStyle.Fill; gamePath.BackColor = Color.FromArgb(20, 23, 33); gamePath.ForeColor = Color.White; gamePath.Margin = new Padding(0, 4, 10, 0);
        StyleButton(browse, Color.FromArgb(38, 48, 67), Color.FromArgb(190, 160, 112)); browse.Dock = DockStyle.Fill; browse.Click += (_, _) => BrowseGame();
        pathRow.Controls.Add(gamePath, 0, 0); pathRow.Controls.Add(browse, 1, 0);
        gameCard.Controls.Add(pathRow); gameCard.Controls.Add(gameTitle);
        root.Controls.Add(gameCard, 0, 1);

        var stateCard = Card(); stateCard.Padding = new Padding(16);
        var stateCaption = new Label { Text = "INSTALLATION STATUS", ForeColor = muted, Font = new Font("Segoe UI Semibold", 8.5F), Dock = DockStyle.Top, Height = 20 };
        status.Dock = DockStyle.Fill; status.TextAlign = ContentAlignment.MiddleLeft;
        stateCard.Controls.Add(status); stateCard.Controls.Add(stateCaption);
        root.Controls.Add(stateCard, 0, 2);

        var actions = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 3, RowCount = 1, Padding = new Padding(0, 12, 0, 8), BackColor = Color.Transparent };
        for (int i = 0; i < 3; i++) actions.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 33.333F));
        StyleButton(install, Color.FromArgb(126, 48, 62), Color.FromArgb(222, 157, 145));
        StyleButton(uninstall, Color.FromArgb(45, 54, 72), Color.FromArgb(133, 153, 177));
        StyleButton(reinstall, Color.FromArgb(126, 91, 53), Color.FromArgb(225, 190, 128));
        install.Click += async (_, _) => await RunAction("Install", false);
        uninstall.Click += async (_, _) => await RunAction("Uninstall", false);
        reinstall.Click += async (_, _) => await RunAction("Reinstall", true);
        actions.Controls.Add(install, 0, 0); actions.Controls.Add(uninstall, 1, 0); actions.Controls.Add(reinstall, 2, 0);
        root.Controls.Add(actions, 0, 3);

        var logCard = Card(); logCard.Padding = new Padding(14);
        var logTitle = new Label { Text = "ACTIVITY LOG", ForeColor = muted, Dock = DockStyle.Top, Height = 24, Font = new Font("Segoe UI Semibold", 8.5F) };
        log.Dock = DockStyle.Fill; log.BackColor = Color.FromArgb(15, 17, 25); log.ForeColor = Color.FromArgb(213, 219, 232); log.BorderStyle = BorderStyle.None; log.Font = new Font("Consolas", 9F);
        logCard.Controls.Add(log); logCard.Controls.Add(logTitle);
        root.Controls.Add(logCard, 0, 4);

        var footer = new Panel { Dock = DockStyle.Fill, BackColor = Color.Transparent };
        progress.Dock = DockStyle.Left; progress.Width = 210;
        var thanks = new Label { Text = "A heartfelt thank you to Team Cherry\nfor the beautiful world and unforgettable experience you have given us.", ForeColor = Color.FromArgb(190, 177, 143), Font = new Font("Segoe UI", 8F, FontStyle.Italic), AutoSize = false, TextAlign = ContentAlignment.MiddleRight, Anchor = AnchorStyles.Right | AnchorStyles.Bottom, Width = 430, Height = 48 };
        footer.Controls.Add(progress); footer.Controls.Add(thanks);
        footer.Resize += (_, _) => { thanks.Location = new Point(Math.Max(0, footer.ClientSize.Width - thanks.Width), Math.Max(0, footer.ClientSize.Height - thanks.Height)); };
        root.Controls.Add(footer, 0, 5);
    }

    private void LoadWallpaper()
    {
        var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("SilksongGreekManager.Resources.silksong-wallpaper.jpg");
        if (stream is null) return;
        using (stream) BackgroundImage = new Bitmap(stream);
        BackgroundImageLayout = ImageLayout.Stretch;
    }

    private Panel Card() => new() { Dock = DockStyle.Fill, BackColor = panel, BorderStyle = BorderStyle.FixedSingle, Margin = new Padding(0, 5, 0, 5) };
    private static void StyleButton(Button b, Color color, Color accent)
    {
        b.FlatStyle = FlatStyle.Flat; b.FlatAppearance.BorderSize = 1; b.FlatAppearance.BorderColor = accent;
        b.FlatAppearance.MouseOverBackColor = ControlPaint.Light(color, 0.12F);
        b.FlatAppearance.MouseDownBackColor = ControlPaint.Dark(color, 0.12F);
        b.ForeColor = Color.FromArgb(250, 243, 229);
        b.BackColor = color; b.Font = new Font("Segoe UI Semibold", 9.5F); b.Cursor = Cursors.Hand;
        b.Margin = new Padding(5, 4, 5, 4); b.Height = 44;
    }

    private void BrowseGame()
    {
        using var dialog = new FolderBrowserDialog { Description = "Select the Hollow Knight: Silksong game folder", UseDescriptionForTitle = true };
        if (Directory.Exists(gamePath.Text)) dialog.SelectedPath = gamePath.Text;
        if (dialog.ShowDialog(this) == DialogResult.OK)
        {
            gamePath.Text = dialog.SelectedPath;
            RefreshStatus();
        }
    }

    private string? FindGameDirectory()
    {
        var candidates = new List<string>();
        try
        {
            using var key = Registry.CurrentUser.OpenSubKey(@"Software\Valve\Steam");
            var steam = key?.GetValue("SteamPath") as string;
            if (!string.IsNullOrWhiteSpace(steam))
            {
                steam = steam.Replace('/', '\\');
                candidates.Add(Path.Combine(steam, "steamapps", "common", "Hollow Knight Silksong"));
                var libraries = Path.Combine(steam, "steamapps", "libraryfolders.vdf");
                if (File.Exists(libraries))
                {
                    foreach (Match m in Regex.Matches(File.ReadAllText(libraries), @"""path""\s+""([^""]+)"""))
                        candidates.Add(Path.Combine(m.Groups[1].Value.Replace("\\\\", "\\"), "steamapps", "common", "Hollow Knight Silksong"));
                }
            }
        }
        catch { }
        return candidates.FirstOrDefault(IsValidGame);
    }

    private bool IsValidGame(string path) => File.Exists(Path.Combine(path, "Hollow Knight Silksong.exe"));
    private string StateDirectory => Path.Combine(gamePath.Text, ".SilksongGreek", "state");
    private bool IsInstalled => File.Exists(Path.Combine(StateDirectory, "manifest.json"));

    private void RefreshStatus()
    {
        bool valid = IsValidGame(gamePath.Text);
        bool installed = valid && IsInstalled;
        status.Text = !valid ? "●  Game folder not detected — choose the correct directory." :
            installed ? "●  Greek language pack is installed." : "●  Greek language pack is not installed.";
        status.ForeColor = !valid ? Color.FromArgb(240, 180, 90) : installed ? Color.FromArgb(95, 214, 157) : muted;
        install.Enabled = valid && !installed && !busy;
        uninstall.Enabled = valid && installed && !busy;
        reinstall.Enabled = valid && installed && !busy;
    }

    private async Task RunAction(string action, bool reinstall)
    {
        if (busy) return;
        if (!IsValidGame(gamePath.Text))
        {
            MessageBox.Show(this, "Select the folder containing Hollow Knight Silksong.exe.", "Game not found", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            return;
        }
        if (action == "Uninstall" && MessageBox.Show(this, "This will remove the Greek pack and restore files backed up before installation. Continue?", "Confirm uninstall", MessageBoxButtons.YesNo, MessageBoxIcon.Warning) != DialogResult.Yes) return;
        if (reinstall && MessageBox.Show(this, "The current Greek pack will be removed and a fresh copy will be installed. If the new installation fails, the original game/mod files will be restored and you can run Install again. Continue?", "Confirm reinstall", MessageBoxButtons.YesNo, MessageBoxIcon.Warning) != DialogResult.Yes) return;

        SetBusy(true);
        try
        {
            var (script, payload) = PrepareResources();
            if (reinstall || action == "Uninstall")
            {
                AppendLog("Restoring files from the previous installation…");
                await ExecutePowerShell(script, "Uninstall", null);
            }
            if (action != "Uninstall")
            {
                AppendLog(action == "Install" ? "Installing Greek language pack…" : "Deploying fresh pack…");
                await ExecutePowerShell(script, "Install", payload);
            }
            AppendLog("Operation completed successfully.");
            RefreshStatus();
            MessageBox.Show(this, action + " completed successfully.", "Silksong Greek Manager", MessageBoxButtons.OK, MessageBoxIcon.Information);
        }
        catch (Exception ex)
        {
            AppendLog("ERROR: " + ex.Message);
            MessageBox.Show(this, ex.Message, "Operation failed", MessageBoxButtons.OK, MessageBoxIcon.Error);
            RefreshStatus();
        }
        finally { SetBusy(false); RefreshStatus(); }
    }

    private (string Script, string Payload) PrepareResources()
    {
        Directory.CreateDirectory(appData);
        string script = Path.Combine(appData, "Deploy-Payload.ps1");
        string payload = Path.Combine(appData, "payload");
        using (var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("SilksongGreekManager.Resources.Deploy-Payload.ps1") ?? throw new InvalidOperationException("Embedded deployment engine is missing."))
        using (var file = File.Create(script)) stream.CopyTo(file);
        if (Directory.Exists(payload)) Directory.Delete(payload, true);
        Directory.CreateDirectory(payload);
        using var zipStream = Assembly.GetExecutingAssembly().GetManifestResourceStream("SilksongGreekManager.Resources.payload.zip") ?? throw new InvalidOperationException("Embedded translation payload is missing.");
        using var archive = new ZipArchive(zipStream, ZipArchiveMode.Read);
        foreach (var entry in archive.Entries)
        {
            if (string.IsNullOrEmpty(entry.Name)) continue;
            var target = Path.GetFullPath(Path.Combine(payload, entry.FullName));
            var prefix = Path.GetFullPath(payload) + Path.DirectorySeparatorChar;
            if (!target.StartsWith(prefix, StringComparison.OrdinalIgnoreCase)) throw new InvalidDataException("Unsafe path in embedded payload.");
            Directory.CreateDirectory(Path.GetDirectoryName(target)!);
            entry.ExtractToFile(target, true);
        }
        return (script, payload);
    }

    private async Task ExecutePowerShell(string script, string mode, string? payload)
    {
        var ps = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Windows), "System32", "WindowsPowerShell", "v1.0", "powershell.exe");
        var state = StateDirectory;
        var psi = new ProcessStartInfo(ps) { UseShellExecute = false, RedirectStandardOutput = true, RedirectStandardError = true, CreateNoWindow = true };
        psi.ArgumentList.Add("-NoProfile"); psi.ArgumentList.Add("-NonInteractive"); psi.ArgumentList.Add("-ExecutionPolicy"); psi.ArgumentList.Add("Bypass");
        psi.ArgumentList.Add("-File"); psi.ArgumentList.Add(script);
        psi.ArgumentList.Add("-Mode"); psi.ArgumentList.Add(mode);
        psi.ArgumentList.Add("-GameDir"); psi.ArgumentList.Add(gamePath.Text);
        psi.ArgumentList.Add("-StateDir"); psi.ArgumentList.Add(state);
        if (payload is not null) { psi.ArgumentList.Add("-PayloadDir"); psi.ArgumentList.Add(payload); }
        using var process = new Process { StartInfo = psi, EnableRaisingEvents = true };
        var output = new StringBuilder();
        process.OutputDataReceived += (_, e) => { if (e.Data is not null) { lock (output) output.AppendLine(e.Data); BeginInvoke((Action)(() => AppendLog(e.Data))); } };
        process.ErrorDataReceived += (_, e) => { if (e.Data is not null) { lock (output) output.AppendLine(e.Data); BeginInvoke((Action)(() => AppendLog(e.Data))); } };
        if (!process.Start()) throw new InvalidOperationException("Could not start Windows PowerShell.");
        process.BeginOutputReadLine(); process.BeginErrorReadLine();
        await process.WaitForExitAsync();
        if (process.ExitCode != 0) throw new InvalidOperationException("Deployment engine exited with code " + process.ExitCode + ". See Activity Log for details.");
    }

    private void SetBusy(bool value)
    {
        busy = value; progress.Visible = value; browse.Enabled = !value; gamePath.Enabled = !value;
        RefreshStatus();
        if (value) { install.Enabled = uninstall.Enabled = reinstall.Enabled = false; }
    }

    private void AppendLog(string message)
    {
        if (InvokeRequired) { BeginInvoke((Action)(() => AppendLog(message))); return; }
        log.AppendText($"[{DateTime.Now:HH:mm:ss}] {message}{Environment.NewLine}");
    }
}