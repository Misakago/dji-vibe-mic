using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

namespace DjiMicButton
{
    internal static class Native
    {
        public const int WM_INPUT = 0x00FF, WM_INPUT_DEVICE_CHANGE = 0x00FE;
        public const int WM_KEYDOWN = 0x100, WM_KEYUP = 0x101, WM_SYSKEYDOWN = 0x104, WM_SYSKEYUP = 0x105;
        public const int VK_VOLUME_DOWN = 0xAE, VK_VOLUME_UP = 0xAF;
        public const int DjiVendor = 0x2CA3;
        public static readonly IntPtr Mine = new IntPtr(0x444A4931); // marks keystrokes this app sends

        public delegate IntPtr HookProc(int code, IntPtr wParam, IntPtr lParam);

        [StructLayout(LayoutKind.Sequential)]
        public struct KBDLLHOOKSTRUCT { public uint vk, scan, flags, time; public IntPtr extra; }

        [StructLayout(LayoutKind.Sequential)]
        public struct RAWINPUTDEVICE { public ushort page, usage; public uint flags; public IntPtr target; }

        [StructLayout(LayoutKind.Sequential)]
        public struct RAWINPUTDEVICELIST { public IntPtr device; public uint type; }

        [StructLayout(LayoutKind.Sequential)]
        public struct RAWINPUTHEADER { public uint type, size; public IntPtr device, wParam; }

        // The keyboard and mouse variants are larger than the HID one, so the size is fixed at 32.
        [StructLayout(LayoutKind.Explicit, Size = 32)]
        public struct RID_DEVICE_INFO
        {
            [FieldOffset(0)] public uint size;
            [FieldOffset(4)] public uint type;
            [FieldOffset(8)] public uint vendor;
            [FieldOffset(12)] public uint product;
            [FieldOffset(16)] public uint version;
            [FieldOffset(20)] public ushort page;
            [FieldOffset(22)] public ushort usage;
        }

        [StructLayout(LayoutKind.Sequential)]
        public struct KEYBDINPUT { public ushort vk, scan; public uint flags, time; public IntPtr extra; }

        [StructLayout(LayoutKind.Sequential)]
        public struct MOUSEINPUT { public int dx, dy; public uint data, flags, time; public IntPtr extra; }

        [StructLayout(LayoutKind.Explicit)]
        public struct INPUTUNION
        {
            [FieldOffset(0)] public MOUSEINPUT mouse; // present so that the union has its real size
            [FieldOffset(0)] public KEYBDINPUT key;
        }

        [StructLayout(LayoutKind.Sequential)]
        public struct INPUT { public uint type; public INPUTUNION u; }

        [DllImport("user32.dll", SetLastError = true)]
        public static extern IntPtr SetWindowsHookEx(int id, HookProc proc, IntPtr module, uint thread);
        [DllImport("user32.dll")] public static extern bool UnhookWindowsHookEx(IntPtr hook);
        [DllImport("user32.dll")] public static extern IntPtr CallNextHookEx(IntPtr hook, int code, IntPtr w, IntPtr l);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr GetModuleHandle(string name);
        [DllImport("user32.dll", SetLastError = true)]
        public static extern bool RegisterRawInputDevices(RAWINPUTDEVICE[] devices, uint count, uint size);
        [DllImport("user32.dll", SetLastError = true)]
        public static extern uint GetRawInputDeviceList([Out] RAWINPUTDEVICELIST[] list, ref uint count, uint size);
        [DllImport("user32.dll", SetLastError = true)]
        public static extern uint GetRawInputData(IntPtr input, uint command, IntPtr data, ref uint size, uint header);
        [DllImport("user32.dll", SetLastError = true, EntryPoint = "GetRawInputDeviceInfoW")]
        public static extern uint GetRawInputDeviceInfo(IntPtr device, uint command, ref RID_DEVICE_INFO info, ref uint size);
        [DllImport("user32.dll", SetLastError = true, EntryPoint = "GetRawInputDeviceInfoW")]
        public static extern uint GetRawInputDeviceInfo(IntPtr device, uint command, IntPtr data, ref uint size);
        [DllImport("hid.dll")]
        public static extern int HidP_GetUsages(int type, ushort page, ushort collection, [Out] ushort[] usages,
            ref uint count, IntPtr preparsed, byte[] report, uint length);
        [DllImport("user32.dll", SetLastError = true)]
        public static extern uint SendInput(uint count, INPUT[] inputs, int size);
        [DllImport("user32.dll")] public static extern uint MapVirtualKey(uint code, uint type);
        [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vk);
        [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
        [DllImport("user32.dll")] private static extern uint GetWindowThreadProcessId(IntPtr window, out uint process);
        [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
        [DllImport("user32.dll")] public static extern bool DestroyIcon(IntPtr icon);

        public static bool DeviceInfo(IntPtr device, out RID_DEVICE_INFO info)
        {
            info = new RID_DEVICE_INFO();
            uint size = (uint)Marshal.SizeOf(typeof(RID_DEVICE_INFO));
            info.size = size;
            uint got = GetRawInputDeviceInfo(device, 0x2000000B, ref info, ref size); // RIDI_DEVICEINFO
            return got != 0 && got != uint.MaxValue;
        }

        public static bool IsDji(IntPtr device)
        {
            RID_DEVICE_INFO info;
            return DeviceInfo(device, out info) && info.type == 2 && info.vendor == DjiVendor
                && info.page == 0x0C && info.usage == 1;
        }

        /// Product IDs of the connected DJI receivers whose button Windows can see.
        public static List<uint> DjiProducts()
        {
            var found = new List<uint>();
            uint count = 0, size = (uint)Marshal.SizeOf(typeof(RAWINPUTDEVICELIST));
            GetRawInputDeviceList(null, ref count, size);
            if (count == 0) return found;
            count += 8; // room for a device that appears between the two calls
            var list = new RAWINPUTDEVICELIST[count];
            uint got = GetRawInputDeviceList(list, ref count, size);
            if (got == uint.MaxValue) return found;
            for (int i = 0; i < got; i++)
            {
                RID_DEVICE_INFO info;
                if (list[i].type == 2 && IsDji(list[i].device) && DeviceInfo(list[i].device, out info))
                    found.Add(info.product);
            }
            return found;
        }

        /// The consumer-control usages pressed in each report, or null for an unrelated report.
        public static List<ushort[]> ConsumerReports(IntPtr rawInput, out IntPtr device)
        {
            var reports = new List<ushort[]>();
            device = IntPtr.Zero;
            uint header = (uint)Marshal.SizeOf(typeof(RAWINPUTHEADER)), size = 0;
            GetRawInputData(rawInput, 0x10000003, IntPtr.Zero, ref size, header); // RID_INPUT
            if (size <= header + 8) return reports;
            IntPtr buffer = Marshal.AllocHGlobal((int)size);
            IntPtr preparsed = IntPtr.Zero;
            try
            {
                if (GetRawInputData(rawInput, 0x10000003, buffer, ref size, header) == uint.MaxValue) return reports;
                var head = (RAWINPUTHEADER)Marshal.PtrToStructure(buffer, typeof(RAWINPUTHEADER));
                if (head.type != 2) return reports;
                device = head.device;
                int length = Marshal.ReadInt32(buffer, (int)header), count = Marshal.ReadInt32(buffer, (int)header + 4);
                if (length <= 0 || count <= 0 || (long)length * count > size - header - 8) return reports;

                uint need = 0;
                GetRawInputDeviceInfo(device, 0x20000005, IntPtr.Zero, ref need); // RIDI_PREPARSEDDATA
                if (need == 0) return reports;
                preparsed = Marshal.AllocHGlobal((int)need);
                uint got = GetRawInputDeviceInfo(device, 0x20000005, preparsed, ref need);
                if (got == 0 || got == uint.MaxValue) return reports;

                for (int i = 0; i < count; i++)
                {
                    var report = new byte[length];
                    Marshal.Copy(new IntPtr(buffer.ToInt64() + header + 8 + (long)i * length), report, 0, length);
                    var usages = new ushort[32];
                    uint n = (uint)usages.Length;
                    int status = HidP_GetUsages(0, 0x0C, 0, usages, ref n, preparsed, report, (uint)length);
                    if (status != 0x00110000) { reports.Add(null); continue; }
                    Array.Resize(ref usages, (int)n);
                    reports.Add(usages);
                }
                return reports;
            }
            finally
            {
                Marshal.FreeHGlobal(buffer);
                if (preparsed != IntPtr.Zero) Marshal.FreeHGlobal(preparsed);
            }
        }

        private static INPUT Key(int vk, bool down)
        {
            bool extended = (vk >= 0x21 && vk <= 0x2E) || (vk >= 0x5B && vk <= 0x5D) || vk == 0x6F || vk == 0x90
                || vk == 0xA3 || vk == 0xA5 || (vk >= 0xA6 && vk <= 0xB7);
            var input = new INPUT { type = 1 };
            input.u.key = new KEYBDINPUT
            {
                vk = (ushort)vk,
                scan = (ushort)MapVirtualKey((uint)vk, 0),
                flags = (extended ? 1u : 0u) | (down ? 0u : 2u),
                extra = Mine
            };
            return input;
        }

        public static bool Send(Chord chord)
        {
            var inputs = new List<INPUT>();
            foreach (int vk in chord.Keys) inputs.Add(Key(vk, true));
            for (int i = chord.Keys.Count - 1; i >= 0; i--) inputs.Add(Key(chord.Keys[i], false));
            return Send(inputs);
        }

        public static bool DeleteThenEnter(int characters)
        {
            var inputs = new List<INPUT>();
            for (int i = 0; i < characters; i++) { inputs.Add(Key(0x08, true)); inputs.Add(Key(0x08, false)); }
            inputs.Add(Key(0x0D, true));
            inputs.Add(Key(0x0D, false));
            return Send(inputs);
        }

        /// The voice typing bar can briefly count as the window in front. That is not the user switching windows.
        public static bool IsPassing(IntPtr window)
        {
            if (window == IntPtr.Zero) return true;
            uint id;
            GetWindowThreadProcessId(window, out id);
            try
            {
                using (var process = System.Diagnostics.Process.GetProcessById((int)id))
                    return string.Equals(process.ProcessName, "TextInputHost", StringComparison.OrdinalIgnoreCase);
            }
            catch (Exception) { return false; }
        }

        public static void Send(List<VolumeKey> keys)
        {
            if (keys.Count > 0) Send(keys.ConvertAll(k => Key(k.Vk, k.Down)));
        }

        private static bool Send(List<INPUT> inputs)
        {
            return SendInput((uint)inputs.Count, inputs.ToArray(), Marshal.SizeOf(typeof(INPUT))) == inputs.Count;
        }

        public static bool ModifierHeld()
        {
            foreach (int vk in new[] { 0x10, 0x11, 0x12, 0x5B, 0x5C })
                if ((GetAsyncKeyState(vk) & 0x8000) != 0) return true;
            return false;
        }
    }
}
