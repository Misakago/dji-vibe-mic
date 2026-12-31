using System;
using System.Collections.Generic;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;

namespace DjiMicButton
{
    /// Shows how many presses have been counted and what that will do. It never takes focus, so the text box keeps the cursor, and clicks pass through it.
    internal sealed class MenuOverlay : Form
    {
        private int lit = -2;
        private readonly Font big = new Font(SystemFonts.MessageBoxFont.FontFamily, 13, FontStyle.Bold);
        private readonly Font small = new Font(SystemFonts.MessageBoxFont.FontFamily, 9);
        private float scale = 1;

        public MenuOverlay()
        {
            FormBorderStyle = FormBorderStyle.None;
            ShowInTaskbar = false;
            StartPosition = FormStartPosition.Manual;
            BackColor = Color.FromArgb(32, 32, 32);
            Text = "DJI Mic Button menu";
            DoubleBuffered = true;
            using (var g = Graphics.FromHwnd(IntPtr.Zero)) scale = g.DpiX / 96f;
            Size = new Size((int)(600 * scale), (int)(96 * scale));
        }

        protected override bool ShowWithoutActivation { get { return true; } }

        protected override CreateParams CreateParams
        {
            get
            {
                var p = base.CreateParams;
                p.ExStyle |= 0x08000000 | 0x80 | 0x20 | 0x8; // NOACTIVATE, TOOLWINDOW, TRANSPARENT, TOPMOST
                return p;
            }
        }

        /// Near the top of the screen in use; voice typing shows its own bar near the bottom.
        public void Place(IntPtr window)
        {
            var area = Screen.FromHandle(window).WorkingArea;
            Location = new Point(area.Left + (area.Width - Width) / 2, area.Top + area.Height / 8);
        }

        public void Light(int item)
        {
            if (item != lit) { lit = item; Invalidate(); }
            if (!Visible) Show();
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            int pad = (int)(10 * scale), cell = (Width - pad * 2) / Flow.Items.Length, top = (int)(54 * scale);
            using (var center = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center })
            {
                for (int i = 0; i < Flow.Items.Length; i++)
                {
                    var box = new Rectangle(pad + i * cell + 3, pad, cell - 6, top - pad);
                    if (i == lit) e.Graphics.FillRectangle(Brushes.DarkOrange, box);
                    e.Graphics.DrawString((i + 1) + "  " + Flow.Items[i], big, i == lit ? Brushes.Black : Brushes.Gray, box, center);
                }
                e.Graphics.DrawString("Press again within a second to move right, or wait to use what is lit.", small,
                    Brushes.LightGray, new Rectangle(0, top, Width, Height - top), center);
            }
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing) { big.Dispose(); small.Dispose(); }
            base.Dispose(disposing);
        }
    }

    /// Notices when a dictation app stops recording by itself. It asks Windows which recording
    /// sessions are active; it never opens a microphone. If nothing useful is reported it stays silent.
    internal sealed class MicWatch
    {
        private readonly object gate = new object();
        private HashSet<string> before;
        private bool seen, busy;
        private int missing, run;

        public void Begin()
        {
            int mine;
            lock (gate) { mine = ++run; before = null; seen = false; missing = 0; }
            Query(delegate(HashSet<string> active) { if (mine == run) before = active; });
        }

        /// A recording that began after Begin is still running, as far as Windows says.
        public bool Recording { get { lock (gate) return seen && missing == 0; } }

        /// That recording has ended.
        public bool Stopped { get { lock (gate) return seen && missing >= 3; } }

        /// Refreshes both. Call a few times a second.
        public void Poll()
        {
            int mine;
            lock (gate)
            {
                if (before == null || busy) return;
                busy = true;
                mine = run;
            }
            Query(delegate(HashSet<string> active)
            {
                busy = false;
                if (mine != run || active == null) return;
                active.ExceptWith(before);
                if (active.Count > 0) { seen = true; missing = 0; }
                else if (seen) missing++;
            });
        }

        // Off the main thread, so a slow audio driver cannot hold up the keyboard.
        private void Query(Action<HashSet<string>> done)
        {
            ThreadPool.QueueUserWorkItem(delegate
            {
                HashSet<string> active = null;
                try { active = ActiveSessions(); } catch (Exception) { }
                lock (gate) done(active);
            });
        }

        internal static HashSet<string> ActiveSessions()
        {
            var active = new HashSet<string>();
            var enumerator = (IMMDeviceEnumerator)new MMDeviceEnumerator();
            IMMDeviceCollection devices;
            Check(enumerator.EnumAudioEndpoints(1, 1, out devices)); // capture devices that are active
            uint count;
            Check(devices.GetCount(out count));
            for (uint i = 0; i < count; i++)
            {
                IMMDevice device;
                Check(devices.Item(i, out device));
                var id = typeof(IAudioSessionManager2).GUID;
                object manager;
                if (device.Activate(ref id, 23, IntPtr.Zero, out manager) < 0) continue;
                IAudioSessionEnumerator sessions;
                if (((IAudioSessionManager2)manager).GetSessionEnumerator(out sessions) < 0) continue;
                int n;
                if (sessions.GetCount(out n) < 0) continue;
                for (int j = 0; j < n; j++)
                {
                    IAudioSessionControl2 session;
                    int state;
                    string name;
                    if (sessions.GetSession(j, out session) < 0) continue;
                    if (session.GetState(out state) < 0 || state != 1) continue;
                    if (session.GetSessionInstanceIdentifier(out name) >= 0 && name != null) active.Add(name);
                }
            }
            return active;
        }

        private static void Check(int result) { if (result < 0) Marshal.ThrowExceptionForHR(result); }

        [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")]
        private class MMDeviceEnumerator { }

        [ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        private interface IMMDeviceEnumerator
        {
            [PreserveSig] int EnumAudioEndpoints(int flow, uint states, out IMMDeviceCollection devices);
        }

        [ComImport, Guid("0BD7A1BE-7A1A-44DB-8397-CC5392387B5E"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        private interface IMMDeviceCollection
        {
            [PreserveSig] int GetCount(out uint count);
            [PreserveSig] int Item(uint index, out IMMDevice device);
        }

        [ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        private interface IMMDevice
        {
            [PreserveSig] int Activate(ref Guid id, uint context, IntPtr options,
                [MarshalAs(UnmanagedType.IUnknown)] out object result);
        }

        [ComImport, Guid("77AA99A0-1BD6-484F-8BC7-2C654C9A9B6F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        private interface IAudioSessionManager2
        {
            [PreserveSig] int GetAudioSessionControl(IntPtr session, uint flags, out IntPtr control);
            [PreserveSig] int GetSimpleAudioVolume(IntPtr session, uint flags, out IntPtr volume);
            [PreserveSig] int GetSessionEnumerator(out IAudioSessionEnumerator sessions);
        }

        [ComImport, Guid("E2F5BB11-0570-40CA-ACDD-3AA01277DEE8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        private interface IAudioSessionEnumerator
        {
            [PreserveSig] int GetCount(out int count);
            [PreserveSig] int GetSession(int index, out IAudioSessionControl2 session);
        }

        // Methods must stay in the order Windows declares them, including the unused ones.
        [ComImport, Guid("BFB7FF88-7239-4FC9-8FA2-07C950BE9C6D"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        private interface IAudioSessionControl2
        {
            [PreserveSig] int GetState(out int state);
            [PreserveSig] int GetDisplayName(out IntPtr name);
            [PreserveSig] int SetDisplayName(IntPtr name, IntPtr context);
            [PreserveSig] int GetIconPath(out IntPtr path);
            [PreserveSig] int SetIconPath(IntPtr path, IntPtr context);
            [PreserveSig] int GetGroupingParam(out Guid group);
            [PreserveSig] int SetGroupingParam(IntPtr group, IntPtr context);
            [PreserveSig] int RegisterAudioSessionNotification(IntPtr events);
            [PreserveSig] int UnregisterAudioSessionNotification(IntPtr events);
            [PreserveSig] int GetSessionIdentifier([MarshalAs(UnmanagedType.LPWStr)] out string id);
            [PreserveSig] int GetSessionInstanceIdentifier([MarshalAs(UnmanagedType.LPWStr)] out string id);
        }
    }
}
