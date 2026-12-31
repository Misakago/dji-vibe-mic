// DJI Mic Button: press the button on a DJI Mic Mini to trigger a keyboard shortcut on Windows.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("DJI Mic Button")]
[assembly: AssemblyProduct("DJI Mic Button")]
[assembly: AssemblyVersion("0.5.0.0")]

namespace DjiMicButton
{
    internal static class Program
    {
        [STAThread]
        private static void Main(string[] args)
        {
            bool first;
            using (var mutex = new Mutex(true, "DjiMicButton.SingleInstance", out first))
            {
                Native.SetProcessDPIAware();
                Application.EnableVisualStyles();
                Application.SetCompatibleTextRenderingDefault(false);
                if (!first && !Replace(mutex)) return;
                using (var form = new MainForm(Array.IndexOf(args, "--tray") >= 0))
                    Application.Run(form);
            }
        }

        // An older version left running in the tray would otherwise keep handling the button.
        private static bool Replace(Mutex mutex)
        {
            if (MessageBox.Show("DJI Mic Button is already running. Close that copy and use this one?", "DJI Mic Button",
                MessageBoxButtons.YesNo) != DialogResult.Yes) return false;
            using (var me = Process.GetCurrentProcess())
                foreach (var other in Process.GetProcessesByName("DjiMicButton"))
                    using (other)
                        if (other.Id != me.Id && other.SessionId == me.SessionId)
                            try { other.Kill(); } catch (Exception) { }
            try { if (mutex.WaitOne(5000)) return true; }
            catch (AbandonedMutexException) { return true; }
            MessageBox.Show("The other copy did not close. Right-click the orange dot in the system tray, choose Quit, then try again.", "DJI Mic Button");
            return false;
        }
    }

    internal sealed class MainForm : Form
    {
        private const string RunKey = @"Software\Microsoft\Windows\CurrentVersion\Run";
        private const string RunName = "DjiMicButton";
        private static readonly string SettingsPath = Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "DjiMicButton", "shortcut.txt");

        private static readonly string NoSpokenEnterPath = Path.Combine(Path.GetDirectoryName(SettingsPath), "no-spoken-enter.txt");

        private readonly VolumeGate gate = new VolumeGate();
        private readonly TapDetector tap = new TapDetector();
        private readonly Flow flow = new Flow();
        private readonly MenuOverlay overlay = new MenuOverlay();
        private readonly MicWatch micWatch = new MicWatch();
        private readonly System.Windows.Forms.Timer tick = new System.Windows.Forms.Timer { Interval = 50 };
        private long lastPoll;
        private readonly TextWatch textWatch = new TextWatch();
        private readonly SpokenEnterTracker spoken = new SpokenEnterTracker();
        private IntPtr talkWindow;
        private long enterAt = -1, talkAt, lastRead;
        private bool readable, readWarned;
        private readonly Settle settle = new Settle();
        private Step waiting = Step.None;  // a counted action held until voice typing lets go of the text
        private IntPtr sentWindow;         // set while checking what Enter did
        private string sentText;
        private long checkAt = -1, resendAt = -1;
        private int retries;
        private readonly CheckBox sayEnter = new CheckBox { Text = "Say \"press enter\" to send", AutoSize = true };
        private readonly Stopwatch clock = Stopwatch.StartNew();
        private readonly System.Windows.Forms.Timer replay = new System.Windows.Forms.Timer { Interval = 15 };
        private readonly Native.HookProc hookProc; // kept in a field so it is not garbage collected
        private IntPtr hook;
        private bool connected, paused, quitting, startHidden;

        private Chord chord = Chord.Default;
        private bool capturing;
        private readonly List<int> captured = new List<int>();
        private readonly HashSet<int> captureHeld = new HashSet<int>();

        private readonly Label status = new Label { AutoSize = true };
        private readonly Label shortcut = new Label { AutoSize = true };
        private readonly Button change = new Button { Text = "Change...", AutoSize = true };
        private readonly Button reset = new Button { Text = "Use Win + H", AutoSize = true };
        private readonly CheckBox autostart = new CheckBox { Text = "Start with Windows", AutoSize = true };
        private readonly CheckBox pause = new CheckBox { Text = "Pause", AutoSize = true };
        private readonly ListBox log = new ListBox { Dock = DockStyle.Fill, IntegralHeight = false };
        private readonly NotifyIcon tray = new NotifyIcon();
        private readonly MenuItem pauseItem;
        private readonly Icon onIcon = Dot(Color.DarkOrange), offIcon = Dot(Color.Gray);

        public MainForm(bool hidden)
        {
            startHidden = hidden;
            hookProc = OnHook;
            Text = "DJI Mic Button 0.5";
            Icon = onIcon;
            Font = SystemFonts.MessageBoxFont;
            AutoScaleMode = AutoScaleMode.Font;
            ClientSize = new Size(500, 380);
            MinimumSize = new Size(480, 320);
            StartPosition = FormStartPosition.CenterScreen;

            status.Font = new Font(Font, FontStyle.Bold);
            var keys = Row(new Label { Text = "Talk shortcut:", AutoSize = true }, shortcut, change, reset);
            var options = Row(autostart, pause, sayEnter);
            var layout = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 1, Padding = new Padding(12) };
            layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            layout.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            layout.Controls.Add(status);
            layout.Controls.Add(keys);
            layout.Controls.Add(options);
            var quit = new Button { Text = "Quit app", AutoSize = true };
            quit.Click += delegate { quitting = true; Close(); };
            var copy = new Button { Text = "Copy activity", AutoSize = true };
            copy.Click += delegate
            {
                var lines = new string[log.Items.Count];
                log.Items.CopyTo(lines, 0);
                try { Clipboard.SetText(Text + Environment.NewLine + string.Join(Environment.NewLine, lines)); copy.Text = "Copied"; }
                catch (Exception) { copy.Text = "Try again"; }
            };
            layout.Controls.Add(Row(new Label { Text = "Activity:", AutoSize = true }, copy, quit));
            layout.Controls.Add(log);
            Controls.Add(layout);

            string problem = LoadShortcut();
            ShowShortcut();
            autostart.Checked = AutostartEnabled();
            autostart.CheckedChanged += delegate { SetAutostart(autostart.Checked); };
            sayEnter.Checked = !File.Exists(NoSpokenEnterPath);
            sayEnter.CheckedChanged += delegate { SaveSayEnter(); };
            pause.CheckedChanged += delegate { SetPaused(pause.Checked); };
            change.Click += delegate { if (capturing) EndCapture(false); else BeginCapture(); };
            reset.Click += delegate { EndCapture(false); SaveShortcut(Chord.Default); };
            Deactivate += delegate { EndCapture(false); };
            tick.Tick += delegate { OnTick(); };
            replay.Tick += delegate { FlushVolume(false); };

            pauseItem = new MenuItem("Pause", delegate { pause.Checked = !pause.Checked; });
            tray.ContextMenu = new ContextMenu(new[]
            {
                new MenuItem("Open", delegate { Open(); }),
                pauseItem,
                new MenuItem("-"),
                new MenuItem("Quit", delegate { quitting = true; Close(); })
            });
            tray.DoubleClick += delegate { Open(); };
            tray.Visible = true;

            SystemEvents.PowerModeChanged += OnPower;
            if (problem != null) Log(problem);
            var force = Handle; // creates the window so input arrives even when starting in the tray
        }

        private static FlowLayoutPanel Row(params Control[] items)
        {
            var row = new FlowLayoutPanel { AutoSize = true, Margin = new Padding(0, 6, 0, 0), WrapContents = true };
            foreach (var item in items)
            {
                item.Anchor = AnchorStyles.Left;
                row.Controls.Add(item);
            }
            return row;
        }

        private static Icon Dot(Color color)
        {
            using (var bitmap = new Bitmap(32, 32))
            {
                using (var g = Graphics.FromImage(bitmap))
                using (var brush = new SolidBrush(color))
                {
                    g.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
                    g.FillEllipse(brush, 4, 4, 24, 24);
                }
                IntPtr handle = bitmap.GetHicon();
                try { return (Icon)Icon.FromHandle(handle).Clone(); }
                finally { Native.DestroyIcon(handle); }
            }
        }

        protected override void SetVisibleCore(bool value)
        {
            if (startHidden) { startHidden = false; value = false; }
            base.SetVisibleCore(value);
        }

        private void Open()
        {
            Show();
            if (WindowState == FormWindowState.Minimized) WindowState = FormWindowState.Normal;
            Activate();
        }

        protected override void OnFormClosing(FormClosingEventArgs e)
        {
            if (e.CloseReason == CloseReason.UserClosing && !quitting)
            {
                e.Cancel = true;
                EndCapture(false);
                Hide();
                tray.ShowBalloonTip(3000, "DJI Mic Button", "Still running, so the mic button keeps working. To stop it, open the window and click Quit app.", ToolTipIcon.None);
                return;
            }
            base.OnFormClosing(e);
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing)
            {
                SystemEvents.PowerModeChanged -= OnPower;
                FlushVolume(true);
                RemoveHook();
                tray.Visible = false;
                tray.Dispose();
                replay.Dispose();
                tick.Dispose();
                overlay.Dispose();
            }
            base.Dispose(disposing);
        }

        // ---- device input ----

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            var devices = new[]
            {
                // Consumer controls; INPUTSINK = also in the background, DEVNOTIFY = plug/unplug messages.
                new Native.RAWINPUTDEVICE { page = 0x0C, usage = 1, flags = 0x100 | 0x2000, target = Handle }
            };
            if (!Native.RegisterRawInputDevices(devices, 1, (uint)Marshal.SizeOf(typeof(Native.RAWINPUTDEVICE))))
                Log("Windows refused raw input (error " + Marshal.GetLastWin32Error() + "). The button will not work.");
            RefreshDevices(true);
        }

        protected override void WndProc(ref Message m)
        {
            if (m.Msg == Native.WM_INPUT) OnRawInput(m.LParam);
            else if (m.Msg == Native.WM_INPUT_DEVICE_CHANGE) RefreshDevices(false);
            base.WndProc(ref m);
        }

        private void OnPower(object sender, PowerModeChangedEventArgs e)
        {
            // Windows can silently drop a hook around sleep, so install it afresh.
            if (e.Mode == PowerModes.Resume && IsHandleCreated)
                BeginInvoke((MethodInvoker)delegate { RemoveHook(); RefreshDevices(false); });
        }

        private void RefreshDevices(bool always)
        {
            var products = Native.DjiProducts();
            bool now = products.Count > 0;
            gate.Reset();
            tap.Reset();
            ResetFlow();
            if (now != connected || always)
            {
                connected = now;
                Log(now
                    ? "DJI receiver found (" + string.Join(", ", products.ConvertAll(p => "2CA3:" + p.ToString("X4")).ToArray()) + ")."
                    : "No DJI receiver found. Plug it in by USB.");
            }
            UpdateState();
        }

        private void UpdateState()
        {
            if ((connected && !paused) || capturing) InstallHook();
            else { FlushVolume(true); RemoveHook(); }
            status.Text = paused ? "Paused" : connected ? "Listening for the mic button" : "Waiting for the DJI receiver";
            tray.Text = "DJI Mic Button: " + status.Text;
            tray.Icon = connected && !paused ? onIcon : offIcon;
        }

        private void OnRawInput(IntPtr handle)
        {
            IntPtr device;
            var reports = Native.ConsumerReports(handle, out device);
            if (reports.Count == 0 || paused) return;
            if (!Native.IsDji(device)) return;
            foreach (var usages in reports)
            {
                if (usages == null) continue;
                bool pressed = Array.IndexOf(usages, (ushort)0xE9) >= 0 || Array.IndexOf(usages, (ushort)0xEA) >= 0;
                // Another control on the receiver: record it, because it may be useful to map later.
                if (!pressed && usages.Length > 0)
                    Log("Other DJI control: " + string.Join(", ", Array.ConvertAll(usages, u => "0x" + u.ToString("X"))));
                if (!pressed && !tap.IsDown) continue;
                long now = clock.ElapsedMilliseconds;
                gate.DjiReport(pressed, now);
                if (tap.Report(pressed, now)) Fire(tap.DownAt, now);
            }
        }

        private void Fire(long downAt, long now)
        {
            if (capturing) { Log("Button pressed."); return; }
            if (Native.ModifierHeld()) { Log("Press skipped: Ctrl, Shift, Alt or Win is held."); return; }
            if (enterAt >= 0) { enterAt = -1; Log("Spoken Enter cancelled by the button."); }
            if (waiting != Step.None) { Log("Press ignored: still finishing the last one."); return; }
            StopChecking();
            Do(flow.Press(downAt, now), now);
            OnTick();
            tick.Enabled = Busy;
        }

        private void Do(Step step, long now)
        {
            switch (step)
            {
                case Step.Talk: micWatch.Begin(); BeginReading(now); Send(chord, "Talk"); break;
                case Step.Stop: StopTalk("Stop", now); break;
                case Step.Send: case Step.Undo: case Step.NextBox: waiting = step; break;
            }
        }

        private void StopTalk(string why, long now)
        {
            Send(chord, why);
            settle.Stopped(now);
            textWatch.Begin(); // forget what was read before dictation stopped
        }

        // ---- acting once the text has settled ----

        private void Read(long now)
        {
            if (now - lastRead < 200) return;
            lastRead = now;
            textWatch.Read();
            micWatch.Poll();
        }

        private void WatchWaiting(long now)
        {
            if (flow.Talking || (waiting == Step.None && flow.Count == 0)) return;
            Read(now); // already while presses are being counted, so that no time is lost
            settle.See(textWatch.Latest, now);
            if (waiting == Step.None) return;
            bool late = settle.GaveUp(now);
            if (!settle.Ready(now, micWatch.Recording)) return;
            // Not to the voice typing bar while it closes, and not combined with a key being held.
            if (!late && (Native.IsPassing(Native.GetForegroundWindow()) || Native.ModifierHeld())) return;
            var step = waiting;
            waiting = Step.None;
            if (Native.ModifierHeld()) { Log("Nothing sent: Ctrl, Shift, Alt or Win is held."); return; }
            if (micWatch.Recording) Log("Voice typing still seems to be recording.");
            if (step == Step.Send)
            {
                Send(new Chord(new[] { 0x0D }), "2 presses, send");
                BeginChecking(settle.Text, now);
            }
            else if (step == Step.Undo) Send(new Chord(new[] { 0xA2, 0x5A }), "3 presses, undo");
            else Send(new Chord(new[] { 0x09 }), "4 presses, next box");
        }

        private void BeginChecking(string before, long now)
        {
            retries = 0;
            sentText = before;
            sentWindow = Native.GetForegroundWindow();
            if (before == null) { Log("This text box can't be read, so the app can't check whether it was sent."); return; }
            textWatch.Begin();
            checkAt = now + 600;
        }

        private void StopChecking() { checkAt = resendAt = -1; }

        private void WatchSent(long now)
        {
            if (checkAt < 0 && resendAt < 0) return;
            if (ContainsFocus || Native.GetForegroundWindow() != sentWindow) { StopChecking(); return; }
            if (resendAt >= 0)
            {
                if (now < resendAt || Native.ModifierHeld()) return;
                resendAt = -1;
                Send(new Chord(new[] { 0x0D }), "Send again");
                textWatch.Begin();
                checkAt = now + 600;
                return;
            }
            if (now < checkAt) return;
            string after = textWatch.Latest;
            if (after == null)
            {
                Read(now);
                if (now > checkAt + 2000) { StopChecking(); Log("Could not check whether it was sent."); }
                return;
            }
            checkAt = -1;
            if (!Settle.OnlyAddedLine(sentText, after)) { Log("Enter did not just add a line, so it was probably sent."); return; }
            if (retries++ >= 2) { Log("Enter keeps adding a line here instead of sending."); return; }
            Log("Enter only added a line. Removing it and trying again.");
            Native.Send(new Chord(new[] { 0x08 }));
            resendAt = now + 900;
        }

        private bool Busy { get { return flow.Talking || flow.Count > 0 || enterAt >= 0 || waiting != Step.None || checkAt >= 0 || resendAt >= 0; } }

        private void Send(Chord keys, string what)
        {
            // Enter or Tab here would operate this app's own buttons.
            if (ContainsFocus && keys != chord) { Log(what + ": not sent, because this window is in front."); return; }
            Log(Native.Send(keys) ? what + ": sent " + keys + "." : what + ": Windows blocked " + keys + ".");
        }

        // ---- on-screen press counter ----

        private void ShowCount()
        {
            if (flow.Count == 0) { if (overlay.Visible) overlay.Hide(); return; }
            if (!overlay.Visible) overlay.Place(Native.GetForegroundWindow());
            overlay.Light(flow.Count - 1);
        }

        private void OnTick()
        {
            long now = clock.ElapsedMilliseconds;
            WatchText(now);
            // Wait while the button is down: that press still belongs to the series.
            if (!tap.IsDown) Do(flow.Resolve(now), now);
            WatchWaiting(now);
            WatchSent(now);
            ShowCount();
            if (flow.Talking && now - lastPoll >= 500)
            {
                lastPoll = now;
                micWatch.Poll();
                if (micWatch.Stopped) { flow.EndedByItself(now); Log("Dictation stopped by itself."); }
            }
            if (!Busy) tick.Stop();
        }

        // ---- spoken "press enter" ----

        private void BeginReading(long now)
        {
            spoken.Begin();
            textWatch.Begin();
            var front = Native.GetForegroundWindow();
            talkWindow = Native.IsPassing(front) ? IntPtr.Zero : front;
            talkAt = now;
            lastRead = now;
            readable = readWarned = false;
        }

        private void WatchText(long now)
        {
            if (enterAt >= 0) { FinishSpokenEnter(now); return; }
            if (!flow.Talking || !sayEnter.Checked) return;
            var front = Native.GetForegroundWindow();
            if (talkWindow == IntPtr.Zero && !Native.IsPassing(front)) talkWindow = front;
            string text = textWatch.Latest;
            if (text != null) readable = true;
            else if (!readable && !readWarned && now - talkAt > 4000)
            {
                readWarned = true;
                Log("This text box can't be read, so saying \"press enter\" won't work here. Use the button.");
            }
            if (now - lastRead >= 250) { lastRead = now; textWatch.Read(); }
            if (front != talkWindow || !spoken.See(text, now)) return;
            StopTalk("Heard \"press enter\", stopping", now);
            flow.StopTalking();
            enterAt = now;
        }

        // Dictation has been told to stop. Read the box once more before deleting anything.
        private void FinishSpokenEnter(long now)
        {
            Read(now);
            settle.See(textWatch.Latest, now);
            if (!settle.Ready(now, micWatch.Recording)) return;
            string text = settle.Text;
            enterAt = -1;
            int length = SpokenEnter.Length(text);
            if (length == 0 || Native.GetForegroundWindow() != talkWindow || Native.ModifierHeld())
                Log("Nothing sent: the text, window or keys changed.");
            else if (Native.DeleteThenEnter(length))
            {
                Log("Removed \"press enter\" and sent Enter.");
                BeginChecking(text.Substring(0, text.Length - length), now);
            }
            else Log("Windows blocked Enter.");
        }

        private void ResetFlow()
        {
            enterAt = -1;
            waiting = Step.None;
            StopChecking();
            flow.Reset();
            overlay.Hide();
            tick.Stop();
        }

        // ---- keyboard hook ----

        private void InstallHook()
        {
            if (hook != IntPtr.Zero) return;
            hook = Native.SetWindowsHookEx(13, hookProc, Native.GetModuleHandle(null), 0); // WH_KEYBOARD_LL
            if (hook == IntPtr.Zero)
                Log("Could not watch the volume keys (error " + Marshal.GetLastWin32Error() + "). Presses may also change the volume.");
        }

        private void RemoveHook()
        {
            if (hook == IntPtr.Zero) return;
            Native.UnhookWindowsHookEx(hook);
            hook = IntPtr.Zero;
        }

        // Only volume keys are looked at, except while a new shortcut is being recorded. Any real key
        // press cancels a spoken Enter or a retry; which key it was is not looked at.
        private IntPtr OnHook(int code, IntPtr wParam, IntPtr lParam)
        {
            if (code == 0)
            {
                var key = (Native.KBDLLHOOKSTRUCT)Marshal.PtrToStructure(lParam, typeof(Native.KBDLLHOOKSTRUCT));
                int message = wParam.ToInt32(), vk = (int)key.vk;
                bool down = message == Native.WM_KEYDOWN || message == Native.WM_SYSKEYDOWN;
                if (key.extra != Native.Mine)
                {
                    if (vk == Native.VK_VOLUME_UP || vk == Native.VK_VOLUME_DOWN)
                    {
                        if (connected && !paused)
                        {
                            gate.Keystroke(vk, down, clock.ElapsedMilliseconds);
                            if (gate.HasPending) replay.Start();
                            return new IntPtr(1);
                        }
                    }
                    else if (down && !capturing && (key.flags & 0x10) == 0) { enterAt = -1; StopChecking(); } // typing cancels a spoken Enter and a retry
                    else if (capturing && Record(vk, down)) return new IntPtr(1);
                }
            }
            return Native.CallNextHookEx(hook, code, wParam, lParam);
        }

        private void FlushVolume(bool everything)
        {
            Native.Send(gate.Release(clock.ElapsedMilliseconds, everything));
            if (!gate.HasPending) replay.Stop();
        }

        // ---- choosing a shortcut ----

        private void BeginCapture()
        {
            captured.Clear();
            captureHeld.Clear();
            ResetFlow();
            capturing = true;
            change.Text = "Cancel";
            shortcut.Text = "press keys...";
            UpdateState();
        }

        private bool Record(int vk, bool down)
        {
            if (down)
            {
                captureHeld.Add(vk);
                if (!captured.Contains(vk)) captured.Add(vk);
                return true;
            }
            if (!captureHeld.Remove(vk)) return false; // was already held before recording began
            if (captureHeld.Count == 0) BeginInvoke((MethodInvoker)delegate { EndCapture(true); });
            return true;
        }

        private void EndCapture(bool keep)
        {
            if (!capturing) return;
            capturing = false;
            change.Text = "Change...";
            bool escape = captured.Count == 1 && captured[0] == 0x1B;
            var picked = keep && !escape && captured.Count > 0 && captured.Count <= 6 ? new Chord(captured) : null;
            if (picked != null) SaveShortcut(picked);
            ShowShortcut();
            UpdateState();
        }

        private void ShowShortcut() { shortcut.Text = chord.ToString(); }

        private string LoadShortcut()
        {
            try
            {
                if (!File.Exists(SettingsPath)) return null;
                var saved = Chord.Parse(File.ReadAllText(SettingsPath));
                if (saved == null) return "The saved shortcut was unreadable, so Win + H is used.";
                chord = saved;
                return null;
            }
            catch (Exception e) { return "Could not read the saved shortcut: " + e.Message; }
        }

        private void SaveShortcut(Chord value)
        {
            chord = value;
            ShowShortcut();
            try
            {
                Directory.CreateDirectory(Path.GetDirectoryName(SettingsPath));
                File.WriteAllText(SettingsPath, value.Save());
                Log("Shortcut set to " + value + ".");
            }
            catch (Exception e) { Log("Shortcut changed for now, but could not be saved: " + e.Message); }
        }

        private void SaveSayEnter()
        {
            try
            {
                Directory.CreateDirectory(Path.GetDirectoryName(NoSpokenEnterPath));
                if (sayEnter.Checked) File.Delete(NoSpokenEnterPath);
                else File.WriteAllText(NoSpokenEnterPath, "");
            }
            catch (Exception e) { Log("Could not save that choice: " + e.Message); }
        }

        // ---- options ----

        private void SetPaused(bool value)
        {
            paused = value;
            pauseItem.Checked = value;
            gate.Reset();
            tap.Reset();
            ResetFlow();
            UpdateState();
        }

        private static string RunCommand { get { return "\"" + Application.ExecutablePath + "\" --tray"; } }

        private static bool AutostartEnabled()
        {
            try
            {
                using (var key = Registry.CurrentUser.OpenSubKey(RunKey))
                    return key != null && string.Equals(key.GetValue(RunName) as string, RunCommand, StringComparison.OrdinalIgnoreCase);
            }
            catch { return false; }
        }

        private void SetAutostart(bool on)
        {
            try
            {
                using (var key = Registry.CurrentUser.CreateSubKey(RunKey))
                {
                    if (on) key.SetValue(RunName, RunCommand);
                    else key.DeleteValue(RunName, false);
                }
            }
            catch (Exception e) { Log("Could not change startup: " + e.Message); }
        }

        private void Log(string text)
        {
            log.Items.Add(DateTime.Now.ToString("HH:mm:ss") + "  " + text);
            while (log.Items.Count > 200) log.Items.RemoveAt(0);
            log.TopIndex = Math.Max(0, log.Items.Count - 1);
        }
    }
}
