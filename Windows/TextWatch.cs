using System;
using System.Runtime.CompilerServices;
using System.Threading;
using System.Windows.Automation;
using System.Windows.Automation.Text;

namespace DjiMicButton
{
    /// Reads the few words before the cursor in the focused text box through UI Automation, the interface
    /// screen readers use. Used only while dictating. Nothing is stored or logged.
    internal sealed class TextWatch
    {
        private readonly object gate = new object();
        private string latest;
        private bool busy;
        private int run;

        /// Null until something has been read since Begin, or when the box cannot be read.
        public string Latest { get { lock (gate) return latest; } }

        public void Begin() { lock (gate) { run++; latest = null; } }

        // Off the main thread: a slow app must not hold up the keyboard.
        public void Read()
        {
            int mine;
            lock (gate)
            {
                if (busy) return;
                busy = true;
                mine = run;
            }
            ThreadPool.QueueUserWorkItem(delegate
            {
                string text = null;
                try { text = BeforeCursor(); } catch (Exception) { }
                lock (gate)
                {
                    busy = false;
                    if (mine == run) latest = text;
                }
            });
        }

        [MethodImpl(MethodImplOptions.NoInlining)] // so a missing component fails inside the try above
        private static string BeforeCursor()
        {
            var element = AutomationElement.FocusedElement;
            if (element == null || element.Current.IsPassword) return null;
            object pattern;
            if (!element.TryGetCurrentPattern(TextPattern.Pattern, out pattern)) return null;
            var text = (TextPattern)pattern;
            var selection = text.GetSelection();
            if (selection.Length != 1 || selection[0].GetText(1).Length > 0) return null; // no plain cursor
            var range = selection[0].Clone();
            range.MoveEndpointByUnit(TextPatternRangeEndpoint.Start, TextUnit.Character, -SpokenEnter.Limit);
            var all = text.DocumentRange;
            if (range.CompareEndpoints(TextPatternRangeEndpoint.Start, all, TextPatternRangeEndpoint.Start) < 0)
                range.MoveEndpointByRange(TextPatternRangeEndpoint.Start, all, TextPatternRangeEndpoint.Start);
            return range.GetText(SpokenEnter.Limit * 2);
        }
    }
}
