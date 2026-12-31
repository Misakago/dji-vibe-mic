using System;
using DjiMicButton;
static class Tests
{
    static int n, bad;
    static void Is(bool ok, string name) { n++; if (!ok) { bad++; Console.WriteLine("FAIL " + name); } }
    static int Main()
    {
        const int Up = 0xAF;
        var g = new VolumeGate();
        g.Keystroke(Up, true, 1000); g.DjiReport(true, 1004);
        Is(g.Release(2000, true).Count == 0, "keystroke first, then DJI report");
        g.Keystroke(Up, false, 1100); g.DjiReport(false, 1103); g.Keystroke(Up, false, 1110);
        Is(g.Release(2000, true).Count == 0, "release swallowed, both orders");
        g.Keystroke(Up, true, 1300);
        Is(g.HasPending, "keyboard key after DJI tail is kept");
        Is(g.Release(1340, false).Count == 0, "held until 60 ms");
        g.Keystroke(Up, false, 1345);
        var r = g.Release(1360, false);
        Is(r.Count == 1 && r[0].Down, "down replayed first");
        r = g.Release(1410, false);
        Is(r.Count == 1 && !r[0].Down && !g.HasPending, "up replayed next");

        g = new VolumeGate();
        g.DjiReport(true, 0); g.Keystroke(Up, true, 400); g.Keystroke(Up, true, 900);
        Is(!g.HasPending, "auto-repeat while held swallowed");
        g.Keystroke(Up, true, 3500); Is(g.HasPending, "lost release cannot block volume forever");
        g = new VolumeGate(); g.DjiReport(true, 0); g.Reset(); g.Keystroke(Up, true, 10);
        Is(g.HasPending, "reset on unplug");
        g = new VolumeGate(); g.Keystroke(Up, true, 0); g.DjiReport(true, 200);
        Is(g.Release(200, false).Count == 1, "old keyboard key survives later DJI report");

        var t = new TapDetector();
        Is(!t.Report(true, 0) && t.Report(false, 90), "tap fires on release");
        Is(!t.Report(false, 95), "duplicate release ignored");
        t.Report(true, 200); Is(!t.Report(false, 250), "bounce ignored");
        t.Report(true, 900); Is(t.Report(false, 1000), "next tap");
        t.Report(true, 2000); Is(!t.Report(false, 2700), "long press ignored");
        t.Report(true, 3000); t.Reset(); Is(!t.Report(false, 3050), "unplug mid-press");

        var f = new Flow();
        Is(f.Press(0, 90) == Step.Talk && f.Talking && f.Count == 1, "1 press talks at once");
        Is(f.Resolve(1290) == Step.None && f.Count == 1 && f.Resolve(1291) == Step.None && f.Count == 0, "1 press: nothing more");
        Is(f.Press(5000, 5090) == Step.Stop && !f.Talking, "1 press stops");
        Is(f.Press(5700, 5790) == Step.None && f.Resolve(6990) == Step.None && f.Resolve(6991) == Step.Send, "2 presses send");
        Is(f.Resolve(7100) == Step.None, "only once");
        Is(f.Press(8000, 8090) == Step.Talk && f.Press(8700, 8790) == Step.Stop && f.Press(9400, 9490) == Step.None, "3 presses from idle");
        Is(f.Resolve(10691) == Step.Undo && !f.Talking, "3 presses undo");
        f.Press(20000, 20090); f.Press(20700, 20790); f.Press(21400, 21490); f.Press(22100, 22190);
        Is(f.Resolve(23391) == Step.NextBox, "4 presses next box");
        f.Reset(); f.Press(0, 90);
        Is(f.Press(1290, 1400) == Step.Stop && f.Count == 2, "gap edge counts");
        f.Reset(); f.Press(0, 90); f.Resolve(1291);
        Is(f.Press(1292, 1400) == Step.Stop && f.Count == 1 && f.Resolve(3000) == Step.None, "just too slow: only stops, sends nothing");
        f.Reset(); f.Press(0, 90); f.Resolve(1291); f.EndedByItself(5000);
        Is(f.Press(9000, 9090) == Step.None && f.Resolve(10291) == Step.Talk && f.Talking, "self-ended, 1 press: talk after the gap");
        f.Resolve(12000); f.EndedByItself(15000);
        Is(f.Press(16000, 16090) == Step.None && f.Press(16700, 16790) == Step.None && f.Resolve(17991) == Step.Send && !f.Talking, "self-ended, 2 presses send without toggling");
        f.Reset(); f.Press(0, 90); f.Resolve(1291); f.EndedByItself(5000);
        Is(f.Press(40000, 40090) == Step.Talk, "self-ended long ago: talk at once");
        f.Reset(); f.EndedByItself(5); Is(f.Press(100, 200) == Step.Talk, "end while idle ignored");

        Action<string, int> E = (text, want) => Is(SpokenEnter.Length(text) == want, "phrase in [" + text + "] gave " + SpokenEnter.Length(text));
        E("Press enter", 11); E("Hello there. Press enter.", 13); E("This is a test. Press? Enter.", 14);
        E("OK This is a test. Press enter Press? Enter.", 26); E("Hi! press, enter ", 14); E("line\npress enter", 11);
        E("Then you press enter", 0); E("Press entering", 0); E("Press enter to send", 0); E("Press enter.\n", 0); E("", 0); E(null, 0);
        E("compress enter", 0); E("this is the new app Enter Press? Enter Press? Enter Press? Enter", 39); E("compress? Enter", 0); E("Press the enter", 0); E("OK. Enter.", 0);
        E(new string('a', 189) + "press enter", 0); E("press enter".PadLeft(200, ' '), 0);
        var k = new SpokenEnterTracker(); k.Begin();
        Is(!k.See("Hi.", 0) && !k.See("Hi. Press enter.", 500) && !k.See("Hi. Press enter.", 1200) && k.See("Hi. Press enter.", 1300), "waits to settle");
        k.Begin(); Is(!k.See("Press enter", 0) && !k.See("Press enter", 5000), "text already there does not count");
        f.Reset(); f.Press(0, 90); f.Resolve(1291); f.StopTalking(); Is(f.Press(1500, 1600) == Step.Talk, "talk after spoken enter");

        var w = new Settle();
        Is(w.Ready(0, false), "nothing to wait for if dictation was not just stopped");
        w.Stopped(1000);
        Is(!w.Ready(2499, false) && w.Ready(2500, false), "unreadable box: fixed wait");
        Is(!w.Ready(3000, true) && w.Ready(6000, true), "waits for recording to end, but not forever");
        w.Stopped(1000); w.See("Hel", 1100); w.See("Hello", 2400);
        Is(!w.Ready(3000, false) && w.Ready(3100, false), "waits for the text to stop changing");
        Is(Settle.OnlyAddedLine("Hello", "Hello\n") && Settle.OnlyAddedLine("a\nb", "a\nb\r\n"), "line added");
        Is(!Settle.OnlyAddedLine("Hello", "") && !Settle.OnlyAddedLine("Hello", "Hello") && !Settle.OnlyAddedLine("Hello", "Bye\n"), "sent or unchanged");
        Is(!Settle.OnlyAddedLine("", "\n") && !Settle.OnlyAddedLine("Hello\n", "Hello\n") && !Settle.OnlyAddedLine(null, "x\n"), "no false alarms");
        Is(Settle.OnlyAddedLine(new string('q', 200), new string('q', 199) + "\n"), "cut-off reads");

        Is(Chord.Default.ToString() == "Win + H", "default name");
        Is(new Chord(new[] { 0x44, 0xA2, 0xA4 }).ToString() == "Ctrl + Alt + D", "modifiers first");
        Is(Chord.Parse(Chord.Default.Save()).Save() == "91,72", "round trip");
        foreach (var s in new[] { "", null, "abc", "91,,72", "0", "300", "1,2,3,4,5,6,7" })
            Is(Chord.Parse(s) == null, "rejects " + s);
        Console.WriteLine((n - bad) + "/" + n + " passed");
        return bad;
    }
}
