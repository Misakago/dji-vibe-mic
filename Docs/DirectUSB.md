# Direct USB dictation on macOS

Manual test plan for [Mic Mini 2 and Mobile RX](https://github.com/Misakago/dji-vibe-mic/issues/5). These are expected results. Record each check independently as pass, fail or untested.

## Prepare

1. Use an Apple silicon Mac running macOS 26 or later without the virtual driver for the direct test. Confirm the virtual input is absent in Sound settings. Leave the system default unchanged. Quit any installed copy of the app.
2. From the PR checkout, run `./Scripts/build.sh release`, then `open build/Products.noindex/dji-vibe-mic.app`. Skip installation. Note the commit, macOS version, transmitter and receiver models, firmware and client version.
3. Use one powered transmitter and one receiver. Use a blank local document, never a live chat. Allow Accessibility and Input Monitoring for the test build. Give the dictation client microphone access. Match its start/stop shortcut to **Shortcuts → Dictate**.
4. Start with **Bluetooth Only** and **Dictation Only** off. Note action order, shortcuts and calibration status. If available, use an uncalibrated profile first. Do not erase an existing calibration.

## Direct input without the driver

| Check | Procedure and expected result |
| --- | --- |
| Physical button | Pair the same TX with Mobile RX. Connect via USB, choose **Receiver Only** and enable **Use USB microphone directly**. In Practice, briefly press the TX pairing button once. Expect one pulse and no posted keys. Press again to stop the simulation. |
| Speech source | In the client explicitly select the input shown in Device (for example, Wireless Mic Rx). Check the meter near the TX, then mute and unmute the TX. The signal should follow the TX. If the client changes inputs, record that separately. |
| Toggle | Close Settings and focus the document. Press once to start, speak a disposable phrase, then press once to stop. Expect one start, speech from the TX and one stop. No selector, Send or Undo. |
| Reconnect | Unplug and reconnect on the same port with the same TX. Check the selected input again. Repeat the physical button, speech source and toggle checks. An input name alone cannot identify the TX. |
| Held press | With dictation idle, hold the button and unplug before releasing. Release while disconnected. No delayed shortcut should fire. Check that the old input supplies no more audio. Reconnect on the same port, wait until ready and check for no spontaneous action. The first fresh short press must respond exactly once. Repeat during capture and note any client fallback separately. |

If Practice is required after reconnect, count its first physical pulse separately from the first shortcut outside Settings. Stop any remaining capture manually between cases.

## Return to Bluetooth

1. Quit and reopen while direct USB is enabled. Confirm direct mode remains selected and only Dictate is available.
2. Select **Bluetooth Only**, disconnect the receiver and reconnect the transmitter over Bluetooth. With the saved **Dictation Only** switch off, expect all three actions in the original order, with unchanged shortcuts. An uncalibrated profile must request calibration. A calibrated profile should retain its timing.
3. Once calibrated, open Practice. Check the first press opens the selector, the second confirms the highlighted action and an unconfirmed selection expires. Check Send and Undo only in Practice.
4. Return to **Receiver Only**. Direct input should resume. Disable it and verify the original three actions return. Repeat the round trip and relaunch with **Dictation Only** saved on. Expect only Dictate throughout and no calibration prompt.
5. Report Bluetooth controls separately from audio. On a Mac already set up for virtual forwarding, turn direct input off, select the virtual mic in the client and check Bluetooth and receiver audio separately. Otherwise mark forwarding untested.

## Report

Copy one row per run. Include a short description of any mismatch. Omit recordings, transcripts, raw logs and unique identifiers.

| Build / OS / firmware / client | Physical press | Direct start / speech / stop | Same TX after reconnect | Held unplug / first fresh press | Bluetooth return (off / on) | Virtual forwarding (BT / USB) |
| --- | --- | --- | --- | --- | --- | --- |
| | | | | | | |
