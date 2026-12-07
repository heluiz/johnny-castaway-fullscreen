using System;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Runtime.InteropServices;
using System.Windows.Forms;

class JohnnyCastaway {
    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] static extern int GetSystemMetrics(int index);
    [DllImport("user32.dll")] static extern uint GetDpiForSystem();
    [STAThread] static void Main(string[] args) {
        SetProcessDPIAware();
        Size screenSize = new Size(GetSystemMetrics(0), GetSystemMetrics(1));
        double dpiScale = GetDpiForSystem() / 96.0;
        Size logicalSize = new Size((int)Math.Round(screenSize.Width / dpiScale), (int)Math.Round(screenSize.Height / dpiScale));
        string mode = args.Length == 0 ? (Path.GetExtension(Application.ExecutablePath).Equals(".exe", StringComparison.OrdinalIgnoreCase) ? "/s" : "/c") : args[0].ToLowerInvariant();
        if (mode.StartsWith("/p") || mode.StartsWith("-p")) return;
        bool saver = mode.StartsWith("/s") || mode.StartsWith("-s");
        string root = AppDomain.CurrentDomain.BaseDirectory;
        string app = Path.Combine(root, "original");
        string exe = Path.Combine(root, "runtime", "otvdm-v0.9.0", "otvdm.exe");
        string legacy = Path.Combine(app, "SCRANTIC.EXE");
        try {
            if (!File.Exists(exe) || !File.Exists(legacy)) throw new FileNotFoundException("Arquivos do Johnny Castaway ausentes. Mantenha a pasta completa.");

            var start = new ProcessStartInfo(exe, "\"" + legacy + "\" " + (saver ? "/s" : "/c"));
            start.WorkingDirectory = app; start.UseShellExecute = false; start.CreateNoWindow = true;
            using (Process p = Process.Start(start)) {
                if (p == null) return;
                if (!saver) { p.WaitForExit(); return; }
                Application.EnableVisualStyles();
                try { using (var zoom = new FullscreenView(p, logicalSize, screenSize)) Application.Run(zoom); }
                finally { if (!p.HasExited) { p.CloseMainWindow(); if (!p.WaitForExit(2000)) p.Kill(); } }
            }
        } catch (Exception e) { MessageBox.Show(e.Message, "Johnny Castaway", MessageBoxButtons.OK, MessageBoxIcon.Error); }
    }
}
class FullscreenView : Form {
    [DllImport("user32.dll")] static extern IntPtr GetDC(IntPtr h);
    [DllImport("user32.dll")] static extern int ReleaseDC(IntPtr h, IntPtr dc);
    [DllImport("gdi32.dll")] static extern bool BitBlt(IntPtr d, int x, int y, int w, int h, IntPtr s, int sx, int sy, uint rop);
    [StructLayout(LayoutKind.Sequential)] struct InputInfo { public uint cbSize, dwTime; }
    [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref InputInfo info);
    static uint LastInput() { var info = new InputInfo { cbSize = (uint)Marshal.SizeOf(typeof(InputInfo)) }; return GetLastInputInfo(ref info) ? info.dwTime : 0; }
    readonly Process process;
    readonly Timer timer = new Timer();
    readonly Bitmap frame = new Bitmap(640, 400);
    readonly int sourceX, sourceY;
    bool ready; uint initialInput;
    public FullscreenView(Process p, Size legacySize, Size screenSize) {
        process = p;
        sourceX = Math.Max(0, (legacySize.Width - 640) / 2);
        sourceY = Math.Max(0, (legacySize.Height - 480) / 2);
        FormBorderStyle = FormBorderStyle.None; ShowInTaskbar = false;
        StartPosition = FormStartPosition.Manual; Bounds = new Rectangle(Point.Empty, screenSize);
        TopMost = true; BackColor = Color.Black; DoubleBuffered = true;
        Opacity = 0; timer.Interval = 33; timer.Tick += Tick; timer.Start();
    }
    protected override bool ShowWithoutActivation { get { return true; } }
    protected override CreateParams CreateParams {
        get { var p = base.CreateParams; p.ExStyle |= 0x08000000 | 0x00000020 | 0x00000080; return p; }
    }
    void Tick(object sender, EventArgs e) {
        process.Refresh();
        if (process.HasExited) { Close(); return; }
        if (ready && initialInput != 0 && LastInput() != initialInput) { Close(); return; }
        IntPtr window = process.MainWindowHandle;
        if (window == IntPtr.Zero) return;
        IntPtr src = GetDC(window); if (src == IntPtr.Zero) return;
        try {
            using (Graphics g = Graphics.FromImage(frame)) {
                IntPtr dst = g.GetHdc();
                try { if (!BitBlt(dst, 0, 0, 640, 400, src, sourceX, sourceY, 0x00CC0020)) return; }
                finally { g.ReleaseHdc(dst); }
            }
        } finally { ReleaseDC(window, src); }
        if (!ready) { initialInput = LastInput(); ready = true; Opacity = 1; }
        Invalidate();
    }
    protected override void OnPaint(PaintEventArgs e) {
        e.Graphics.Clear(Color.Black);
        if (!ready) return;
        e.Graphics.InterpolationMode = InterpolationMode.NearestNeighbor;
        e.Graphics.PixelOffsetMode = PixelOffsetMode.Half;
        float scale = Math.Max(ClientSize.Width / 640f, ClientSize.Height / 400f);
        int w = (int)Math.Ceiling(640 * scale), h = (int)Math.Ceiling(400 * scale);
        e.Graphics.DrawImage(frame, new Rectangle((ClientSize.Width-w)/2, (ClientSize.Height-h)/2, w, h), 0, 0, 640, 400, GraphicsUnit.Pixel);
    }
    protected override void Dispose(bool disposing) { if (disposing) { timer.Dispose(); frame.Dispose(); } base.Dispose(disposing); }
}



