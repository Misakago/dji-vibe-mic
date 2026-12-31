// Pure logic, no Windows calls, so it can be tested anywhere. All times are milliseconds.
using System;
using System.Collections.Generic;
using System.Text.RegularExpressions;

namespace DjiMicButton
{
    public struct VolumeKey
    {
        public int Vk;
        public bool Down;
        public long At;
    }

    /// The DJI receiver reports its button as an ordinary volume key. Windows delivers that twice:
    /// as a volume keystroke (which can be blocked but does not say which device sent it), and as raw
    /// input (which names the device but cannot be blocked). The gate pairs the two up. A volume
    /// keystroke is held briefly: if raw input says it came from DJI it is dropped, otherwise it
    /// is handed back so that the normal volume keys keep working.
    public sealed class VolumeGate
    {
        public const int HoldMs = 60;      // how long an unidentified volume key waits
        public const int TailMs = 150;     // keystrokes this soon after a DJI report belong to it
        public const int MaxHeldMs = 3000; // never trust a "button is down" state longer than this

        private readonly List<VolumeKey> pending = new List<VolumeKey>();
        private long djiAt = long.MinValue / 2;
        private bool djiDown;

        public bool HasPending { get { return pending.Count > 0; } }

        /// Every volume keystroke given here must be blocked; it comes back from Release if it is not DJI's.
        public void Keystroke(int vk, bool down, long now)
        {
            if (IsDji(now)) return;
            pending.Add(new VolumeKey { Vk = vk, Down = down, At = now });
        }

        public void DjiReport(bool down, long now)
        {
            djiDown = down;
            djiAt = now;
            pending.RemoveAll(k => now - k.At <= HoldMs);
        }

        private bool IsDji(long now)
        {
            return now - djiAt <= (djiDown ? MaxHeldMs : TailMs);
        }

        public List<VolumeKey> Release(long now, bool everything)
        {
            var ready = new List<VolumeKey>();
            while (pending.Count > 0 && (everything || now - pending[0].At >= HoldMs))
            {
                ready.Add(pending[0]);
                pending.RemoveAt(0);
            }
            return ready;
        }

        public void Reset()
        {
            djiDown = false;
            djiAt = long.MinValue / 2;
        }
    }

    /// Turns down/up reports into single taps. Fires on release; long presses (pairing) and bounce are ignored.
    public sealed class TapDetector
    {
        public const int LongPressMs = 700;
        public const int RepeatMs = 200;

        private bool down;
        private long downAt;
        private long lastTap = long.MinValue / 2;

        public bool IsDown { get { return down; } }
        public long DownAt { get { return downAt; } }

        public bool Report(bool pressed, long now)
        {
            if (pressed == down) return false;
            down = pressed;
            if (pressed) { downAt = now; return false; }
            if (now - downAt >= LongPressMs) return false;
            if (now - lastTap < RepeatMs) return false;
            lastTap = now;
            return true;
        }

        public void Reset() { down = false; }
    }

    public enum Step { None, Talk, Stop, Send, Undo, NextBox }

    /// Counts presses: 1 talks or stops, 2 sends, 3 undoes, 4 moves to the next box. The first press acts at
    /// once so that talking is not delayed. The others act when no further press has come for GapMs.
    ///
    /// The gap is long on purpose: two very quick presses can make the Mic Mini itself change mode, so the
    /// presses should be about 0.6 to 1 second apart.
    public sealed class Flow
    {
        public static readonly string[] Items = { "Talk / stop", "Send", "Undo", "Next box" };
        public const int GapMs = 1200; // from letting go to the next press
        public const int AfterEndMs = 30000;

        private long releasedAt, endedAt = long.MinValue / 2;
        private bool talkLater;

        public bool Talking { get; private set; }
        public int Count { get; private set; }

        /// Call when the button is let go. The result, if any, should happen immediately.
        public Step Press(long downAt, long now)
        {
            if (Count > 0 && Count < Items.Length && downAt - releasedAt <= GapMs)
            {
                Count++;
                releasedAt = now;
                talkLater = false;
                // The first press of a series from idle started dictation, which was not what was wanted.
                if (Count == 2 && Talking) { Talking = false; return Step.Stop; }
                return Step.None;
            }
            Count = 1;
            releasedAt = now;
            if (Talking) { Talking = false; return Step.Stop; }
            // Dictation ended by itself a moment ago. Wait: this may be the start of a double press.
            if (now - endedAt < AfterEndMs) { talkLater = true; return Step.None; }
            Talking = true;
            return Step.Talk;
        }

        /// Call regularly while Count is above zero, but not while the button is down.
        public Step Resolve(long now)
        {
            if (Count == 0 || now - releasedAt <= GapMs) return Step.None;
            int count = Count;
            Count = 0;
            endedAt = long.MinValue / 2;
            switch (count)
            {
                case 1:
                    if (!talkLater) return Step.None;
                    talkLater = false;
                    Talking = true;
                    return Step.Talk;
                case 2: return Step.Send;
                case 3: return Step.Undo;
                default: return Step.NextBox;
            }
        }

        /// The dictation app stopped listening by itself, so the next press must not toggle it back on.
        public void EndedByItself(long now) { if (Talking) { Talking = false; endedAt = now; } }

        /// Dictation was stopped by something other than the button.
        public void StopTalking() { Talking = false; }

        public void Reset() { Talking = talkLater = false; Count = 0; endedAt = long.MinValue / 2; }
    }

    /// Decides when voice typing has let go of the text after being told to stop. A key that arrives earlier can
    /// be taken as part of the dictation: Enter then adds a line instead of sending.
    public sealed class Settle
    {
        public const int MinMs = 1500, StableMs = 700, MaxMs = 5000;
        private long stoppedAt = long.MinValue / 2, changedAt;
        private string last;

        public string Text { get { return last; } }

        public void Stopped(long now) { stoppedAt = changedAt = now; last = null; }

        public void See(string text, long now)
        {
            if (text == null || text == last) return;
            last = text;
            changedAt = now;
        }

        public bool GaveUp(long now) { return now - stoppedAt >= MaxMs; }

        public bool Ready(long now, bool recording)
        {
            if (GaveUp(now)) return true;
            return !recording && now - stoppedAt >= MinMs && (last == null || now - changedAt >= StableMs);
        }

        /// True if the only effect of Enter was a new line after the same text.
        public static bool OnlyAddedLine(string before, string after)
        {
            if (string.IsNullOrEmpty(before) || string.IsNullOrEmpty(after)) return false;
            string a = before.TrimEnd('\r', '\n'), b = after.TrimEnd('\r', '\n');
            if (a.Length == 0 || after.Length - b.Length <= before.Length - a.Length) return false;
            // Both reads are cut to a maximum length, so compare only the end.
            string tail = a.Length > 40 ? a.Substring(a.Length - 40) : a;
            return b.EndsWith(tail, StringComparison.Ordinal);
        }
    }

    /// Finds a spoken "press enter" that the dictation app typed as text. It has to be the last thing before
    /// the cursor and a sentence of its own, so "then press enter" inside a sentence is left alone.
    /// "Press? Enter" with punctuation inside is what Windows types for the command, and counts anywhere.
    public static class SpokenEnter
    {
        public const int Limit = 200; // characters read before the cursor

        private static readonly Regex Phrase = new Regex(
            @"(?:(?:^|(?<=[.!?\u2026\r\n]))[ \t\u00A0]*|[ \u00A0]*(?<![a-z])(?=press[.,?!]))(?:press[ \u00A0.,?!]{1,4}enter(?![a-z])[ \u00A0.,?!\u2026]*)+\z",
            RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);

        /// How many characters to delete, or 0 if the phrase is not there.
        public static int Length(string beforeCursor)
        {
            if (string.IsNullOrEmpty(beforeCursor)) return 0;
            // A full-length read was probably cut off, so its first character is not the start of the text.
            var match = Phrase.Match(beforeCursor.Length >= Limit ? "x" + beforeCursor : beforeCursor);
            return match.Success ? match.Length : 0;
        }
    }

    /// Waits until a newly dictated "press enter" has stopped changing.
    public sealed class SpokenEnterTracker
    {
        public const int SettleMs = 800;
        private string first, last;
        private long since;

        public void Begin() { first = last = null; }

        public bool See(string text, long now)
        {
            if (text == null) return false;
            if (first == null) first = text;
            if (text != last) { last = text; since = now; }
            return text != first && now - since >= SettleMs && SpokenEnter.Length(text) > 0;
        }
    }

    /// A set of keys pressed in order and released in reverse.
    public sealed class Chord
    {
        public readonly List<int> Keys;

        public Chord(IEnumerable<int> keys)
        {
            Keys = new List<int>();
            foreach (var key in keys)
                if (!Keys.Contains(key)) Keys.Add(key);
            // Modifiers first, whatever order they were pressed in.
            var mods = Keys.FindAll(IsModifier);
            var rest = Keys.FindAll(k => !IsModifier(k));
            Keys.Clear();
            Keys.AddRange(mods);
            Keys.AddRange(rest);
        }

        public static Chord Default { get { return new Chord(new[] { 0x5B, 0x48 }); } } // Win+H

        public static bool IsModifier(int vk)
        {
            return (vk >= 0x10 && vk <= 0x12) || vk == 0x5B || vk == 0x5C || (vk >= 0xA0 && vk <= 0xA5);
        }

        public string Save()
        {
            return string.Join(",", Keys.ConvertAll(k => k.ToString()).ToArray());
        }

        public static Chord Parse(string text)
        {
            var keys = new List<int>();
            foreach (var part in (text ?? "").Split(','))
            {
                int vk;
                if (!int.TryParse(part.Trim(), out vk) || vk < 1 || vk > 254) return null;
                keys.Add(vk);
            }
            return keys.Count > 0 && keys.Count <= 6 ? new Chord(keys) : null;
        }

        public override string ToString()
        {
            return string.Join(" + ", Keys.ConvertAll(Name).ToArray());
        }

        private static string Name(int vk)
        {
            switch (vk)
            {
                case 0x5B: case 0x5C: return "Win";
                case 0x10: case 0xA0: case 0xA1: return "Shift";
                case 0x11: case 0xA2: return "Ctrl";
                case 0xA3: return "Right Ctrl";
                case 0x12: case 0xA4: return "Alt";
                case 0xA5: return "Right Alt";
                case 0x0D: return "Enter";
                case 0x20: return "Space";
                case 0x09: return "Tab";
                case 0x08: return "Backspace";
            }
            if ((vk >= 0x30 && vk <= 0x39) || (vk >= 0x41 && vk <= 0x5A)) return ((char)vk).ToString();
            return ((System.Windows.Forms.Keys)vk).ToString();
        }
    }
}
