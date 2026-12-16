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
    private readonly Color bg = Color.FromArgb(12, 15, 23);
    private readonly Color panel = Color.FromArgb(19, 25, 37);
    private readonly Color muted = Color.FromArgb(157, 165, 185);
    private readonly TextBox gamePath = new() { ReadOnly = true, BorderStyle = BorderStyle.FixedSingle };
    private readonly Label status = new() { AutoSize = true, Font = new Font("Segoe UI Semibold", 10F) };
    private readonly TextBox log = new() { Multiline = true, ReadOnly = true, ScrollBars = ScrollBars.Vertical, WordWrap = true };
    private readonly ProgressBar progress = new() { Style = ProgressBarStyle.Marquee, Visible = false, MarqueeAnimationSpeed = 25 };
    private readonly SilkButton install = new() { Text = "INSTALL GREEK", Accent = Color.FromArgb(190, 83, 91), BackColor = Color.FromArgb(55, 29, 39) };
    private readonly SilkButton uninstall = new() { Text = "UNINSTALL", Accent = Color.FromArgb(122, 145, 170), BackColor = Color.FromArgb(31, 40, 55) };
    private readonly SilkButton reinstall = new() { Text = "REINSTALL", Accent = Color.FromArgb(218, 172, 103), BackColor = Color.FromArgb(54, 43, 31) };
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
        DoubleBuffered = true;
        var root = new TableLayoutPanel { Dock = DockStyle.Fill, Padding = new Padding(30, 22, 30, 22), ColumnCount = 1, RowCount = 6, BackColor = Color.Transparent };
        root.RowStyles.Add(new RowStyle(SizeType.Absolute, 100));
        root.RowStyles.Add(new RowStyle(SizeType.Absolute, 116));
        root.RowStyles.Add(new RowStyle(SizeType.Absolute, 82));
        root.RowStyles.Add(new RowStyle(SizeType.Absolute, 86));
        root.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
        root.RowStyles.Add(new RowStyle(SizeType.Absolute, 58));
        Controls.Add(root);

        var header = new Panel { Dock = DockStyle.Fill, BackColor = Color.Transparent };
        var eyebrow = new Label { Text = "PHARLOOM  /  LANGUAGE COMPANION", Font = new Font("Segoe UI Semibold", 8.5F), ForeColor = Color.FromArgb(204, 160, 115), AutoSize = true, Location = new Point(2, 1) };
        var title = new Label { Text = "SILKSONG", Font = new Font("Georgia", 29F, FontStyle.Bold), ForeColor = Color.FromArgb(248, 239, 222), AutoSize = true, Location = new Point(0, 20) };
        var subtitle = new Label { Text = "GREEK LANGUAGE PACK", Font = new Font("Segoe UI Semibold", 9F), ForeColor = Color.FromArgb(190, 198, 211), AutoSize = true, Location = new Point(4, 70) };
        var version = new Label { Text = "VERSION  0.2.0", ForeColor = Color.FromArgb(203, 174, 130), Font = new Font("Segoe UI Semibold", 8F), AutoSize = true, Anchor = AnchorStyles.Top | AnchorStyles.Right };
        header.Controls.AddRange(new Control[] { eyebrow, title, subtitle, version });
        header.Resize += (_, _) => version.Location = new Point(header.ClientSize.Width - version.Width, 28);
        root.Controls.Add(header, 0, 0);

        var gameCard = Card();
        gameCard.Padding = new Padding(18, 14, 18, 14);
        var gameTitle = new Label { Text = "01   GAME DIRECTORY", ForeColor = Color.FromArgb(205, 169, 124), Font = new Font("Segoe UI Semibold", 8.5F), AutoSize = true, Dock = DockStyle.Top };
        var pathRow = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 2, RowCount = 1, Padding = new Padding(0, 10, 0, 0), BackColor = Color.Transparent };
        pathRow.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        pathRow.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 122));
        gamePath.Dock = DockStyle.Fill; gamePath.BackColor = Color.FromArgb(13, 18, 27); gamePath.ForeColor = Color.FromArgb(231, 231, 228); gamePath.BorderStyle = BorderStyle.FixedSingle; gamePath.Font = new Font("Segoe UI", 9F); gamePath.Margin = new Padding(0, 5, 12, 0);
        StyleButton(browse, Color.FromArgb(35, 44, 60), Color.FromArgb(191, 157, 111)); browse.Dock = DockStyle.Fill; browse.Text = "CHOOSE FOLDER"; browse.Font = new Font("Segoe UI Semibold", 8F); browse.Click += (_, _) => BrowseGame();
        pathRow.Controls.Add(gamePath, 0, 0); pathRow.Controls.Add(browse, 1, 0);
        gameCard.Controls.Add(pathRow); gameCard.Controls.Add(gameTitle);
        root.Controls.Add(gameCard, 0, 1);

        var stateCard = Card(); stateCard.Padding = new Padding(18, 12, 18, 12);
        var stateCaption = new Label { Text = "02   INSTALLATION STATUS", ForeColor = Color.FromArgb(205, 169, 124), Font = new Font("Segoe UI Semibold", 8.5F), Dock = DockStyle.Top, Height = 22 };
        status.Dock = DockStyle.Fill; status.TextAlign = ContentAlignment.MiddleLeft; status.Font = new Font("Segoe UI Semibold", 10F);
        stateCard.Controls.Add(status); stateCard.Controls.Add(stateCaption);
        root.Controls.Add(stateCard, 0, 2);

        var actions = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 3, RowCount = 1, Padding = new Padding(0, 12, 0, 9), BackColor = Color.Transparent };
        for (int i = 0; i < 3; i++) actions.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 33.333F));
        StyleButton(install, install.BackColor, install.Accent);
        StyleButton(uninstall, uninstall.BackColor, uninstall.Accent);
        StyleButton(reinstall, reinstall.BackColor, reinstall.Accent);
        install.Click += async (_, _) => await RunAction("Install", false);
        uninstall.Click += async (_, _) => await RunAction("Uninstall", false);
        reinstall.Click += async (_, _) => await RunAction("Reinstall", true);
        actions.Controls.Add(install, 0, 0); actions.Controls.Add(uninstall, 1, 0); actions.Controls.Add(reinstall, 2, 0);
        root.Controls.Add(actions, 0, 3);

        var logCard = Card(); logCard.Padding = new Padding(17, 13, 17, 14);
        var logTitle = new Label { Text = "03   ACTIVITY  /  DEPLOYMENT OUTPUT", ForeColor = Color.FromArgb(205, 169, 124), Dock = DockStyle.Top, Height = 26, Font = new Font("Segoe UI Semibold", 8.5F) };
        log.Dock = DockStyle.Fill; log.BackColor = Color.FromArgb(12, 16, 24); log.ForeColor = Color.FromArgb(211, 218, 228); log.BorderStyle = BorderStyle.None; log.Font = new Font("Cascadia Mono", 8.5F);
        logCard.Controls.Add(log); logCard.Controls.Add(logTitle);
        root.Controls.Add(logCard, 0, 4);

        var footer = new Panel { Dock = DockStyle.Fill, BackColor = Color.Transparent };
        progress.Dock = DockStyle.Left; progress.Width = 210;
        var thanks = new Label { Text = "A heartfelt thank you to Team Cherry\nfor the world that made this journey possible.", ForeColor = Color.FromArgb(192, 174, 143), Font = new Font("Georgia", 8.5F, FontStyle.Italic), AutoSize = false, TextAlign = ContentAlignment.MiddleRight, Anchor = AnchorStyles.Right | AnchorStyles.Bottom, Width = 430, Height = 50 };
        footer.Controls.Add(progress); footer.Controls.Add(thanks);
        footer.Resize += (_, _) => { thanks.Location = new Point(Math.Max(0, footer.ClientSize.Width - thanks.Width), Math.Max(0, footer.ClientSize.Height - thanks.Height)); };
        root.Controls.Add(footer, 0, 5);
    }

    protected override void OnPaintBackground(PaintEventArgs e)
    {
        var g = e.Graphics;
        g.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
        using var baseBrush = new System.Drawing.Drawing2D.LinearGradientBrush(ClientRectangle,
            Color.FromArgb(12, 17, 27), Color.FromArgb(27, 21, 28), 35F);
        g.FillRectangle(baseBrush, ClientRectangle);
        using var glow = new System.Drawing.Drawing2D.PathGradientBrush(new[] {
            new Point(ClientSize.Width - 90, 30), new Point(ClientSize.Width + 120, 10),
            new Point(ClientSize.Width + 60, 310), new Point(ClientSize.Width - 210, 250) });
        glow.CenterColor = Color.FromArgb(48, 177, 115, 77);
        glow.SurroundColors = new[] { Color.Transparent, Color.Transparent, Color.Transparent, Color.Transparent };
        g.FillRectangle(glow, ClientRectangle);
        using var line = new Pen(Color.FromArgb(28, 207, 167, 119), 1F);
        for (int i = 0; i < 7; i++)
        {
            int y = ClientSize.Height - 150 + i * 18;
            g.DrawBezier(line, -30, y, ClientSize.Width / 3, y - 70, ClientSize.Width * 2 / 3, y + 35, ClientSize.Width + 30, y - 45);
        }
        using var edge = new Pen(Color.FromArgb(45, 206, 166, 119), 1F);
        g.DrawLine(edge, 30, 18, ClientSize.Width - 30, 18);
    }

    private Panel Card() => new OrnatePanel { Dock = DockStyle.Fill, BackColor = panel, Margin = new Padding(0, 5, 0, 5) };

    private static void StyleButton(Button b, Color color, Color accent)
    {
        b.BackColor = color; b.ForeColor = Color.FromArgb(249, 240, 222);
        b.Font = new Font("Segoe UI Semibold", 9F); b.Cursor = Cursors.Hand;
        b.Margin = new Padding(6, 4, 6, 4); b.Height = 48;
        if (b is SilkButton themed) themed.Accent = accent;
        else { b.FlatStyle = FlatStyle.Flat; b.FlatAppearance.BorderColor = accent; b.FlatAppearance.BorderSize = 1; }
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
internal sealed class OrnatePanel : Panel
{
    public OrnatePanel() { DoubleBuffered = true; }
    protected override void OnPaint(PaintEventArgs e)
    {
        base.OnPaint(e);
        var g = e.Graphics; g.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
        var r = ClientRectangle; r.Inflate(-1, -1);
        using var path = Rounded(r, 13);
        using var fill = new System.Drawing.Drawing2D.LinearGradientBrush(r, Color.FromArgb(242, 25, 32, 46), Color.FromArgb(242, 16, 22, 34), 90F);
        using var border = new Pen(Color.FromArgb(130, 170, 139, 103), 1F);
        g.FillPath(fill, path); g.DrawPath(border, path);
        using var accent = new Pen(Color.FromArgb(90, 211, 169, 117), 1F);
        g.DrawLine(accent, 15, 1, Math.Min(95, Width - 15), 1);
    }
    internal static System.Drawing.Drawing2D.GraphicsPath Rounded(Rectangle r, int radius)
    {
        int d = radius * 2; var p = new System.Drawing.Drawing2D.GraphicsPath();
        p.AddArc(r.X, r.Y, d, d, 180, 90); p.AddArc(r.Right-d, r.Y, d, d, 270, 90);
        p.AddArc(r.Right-d, r.Bottom-d, d, d, 0, 90); p.AddArc(r.X, r.Bottom-d, d, d, 90, 90); p.CloseFigure(); return p;
    }
}

internal sealed class SilkButton : Button
{
    public Color Accent { get; set; } = Color.FromArgb(205, 164, 112);
    private bool hovered;
    public SilkButton() { FlatStyle = FlatStyle.Flat; FlatAppearance.BorderSize = 0; SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true); }
    protected override void OnMouseEnter(EventArgs e) { hovered = true; Invalidate(); base.OnMouseEnter(e); }
    protected override void OnMouseLeave(EventArgs e) { hovered = false; Invalidate(); base.OnMouseLeave(e); }
    protected override void OnPaint(PaintEventArgs e)
    {
        var g=e.Graphics; g.SmoothingMode=System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
        var r=ClientRectangle; r.Inflate(-2,-3);
        using var path=OrnatePanel.Rounded(r,10);
        var top=hovered?ControlPaint.Light(BackColor,.18F):BackColor;
        using var fill=new System.Drawing.Drawing2D.LinearGradientBrush(r,top,ControlPaint.Dark(BackColor,.12F),90F);
        using var border=new Pen(hovered?ControlPaint.Light(Accent,.2F):Accent,hovered?1.8F:1.2F);
        g.FillPath(fill,path); g.DrawPath(border,path);
        using var shine=new Pen(Color.FromArgb(65,255,255,255),1F); g.DrawLine(shine,r.X+12,r.Y+2,r.Right-12,r.Y+2);
        TextRenderer.DrawText(g,Text,Font,r,Enabled?ForeColor:Color.FromArgb(110,ForeColor),TextFormatFlags.HorizontalCenter|TextFormatFlags.VerticalCenter|TextFormatFlags.EndEllipsis);
    }
}
