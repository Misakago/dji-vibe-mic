# Mic Mini USB receiver · 试按 / Practice

[Windows #6](https://github.com/Misakago/dji-vibe-mic/issues/6) 的第一步是让一代 Mic Mini 短按松开后亮一次，接收器拔插就绪后的第一次短按也亮一次。两端共用 [cases.json](cases.json)。Swift 验证试按回调，C# 示例核对报告边沿与释放时间。真机音量变化需另测。

Start with `one-ms-release` and `first-press-after-reconnect`. Expect one pulse per complete short press, including the first one after the receiver is ready again. The 1 ms gap comes from [one receiver observation](https://github.com/Misakago/dji-vibe-mic/issues/6#issuecomment-8224085715). All sequences are synthetic. The timing limits below describe the app.

The cases adapt the [overlapping usage tests](../RemoteCoreTests/ClicksTests.swift), [short press checks](../MenuAppTests/CompatibilityTests.swift) and [interrupted gesture tests](../MenuAppTests/InteractionTests.swift).

## Run from the repository root

```sh
# Swift on macOS, or the portable suite on Linux
swift test --filter sharedReceiverPractice
./Scripts/test-core-linux.sh --filter sharedReceiverPractice

# Standalone C# example with the .NET 10 SDK
dotnet run --file Tests/ReceiverPractice/CheckReports.cs -- Tests/ReceiverPractice/cases.json
```

## Replay contract, version 1

Start each case disconnected, with an empty button state and a fresh clock. Replay in array order, without sleeping.

- `ms` is the event timestamp in integer milliseconds since the start of the case. Advance the host clock to `ms + delayMs` (default delay zero). Two events can arrive together.
- `connect` and `disconnect` clear all button and gesture state. Never generate an up event on disconnect.
- A `report` holds a complete snapshot of active HID Consumer usages (page `0x0C`) for one receiver. The button is down while either 233 (`0xE9`) or 234 (`0xEA`) is present. Ignore other usages. An empty array releases both. A swap within a single snapshot keeps the button down.
- Compare **every** transition against `downMs` and `upMs` on the event clock. Compare accepted Practice callbacks against `practiceMs` on the host clock. A bounce can cancel a gesture after its first pulse. A pulse does not authorize a shortcut.

The [Swift replay](../MenuAppTests/ReceiverPracticeTests.swift) uses [Shutter and Clicks](../../Sources/RemoteCore/Gestures.swift) through the [Practice input path](../../Sources/MenuApp/Interaction.swift) at normal pace. The reconnect guard includes 990 ms and restarts on a blocked down. A hold must be shorter than 700 ms and a report must be less than 170 ms old. The replay stops at synchronous callbacks. It does not exercise OS callback ordering, timers or shortcut delivery.

[CheckReports.cs](CheckReports.cs) independently checks both edge arrays and requires a separate delivered release for each expected pulse. To test a Windows recognizer, feed it the same events and compare its full list of Practice callback times with `practiceMs`. Keep the native UI and shortcut code out of the replay.

## Windows 11 hardware check

Pair one first-generation Mic Mini transmitter wirelessly to its USB receiver (`2CA3:4011`). Leave shortcuts and volume suppression off. Short-press and release once, unplug the receiver, reconnect, wait for readiness and repeat once. Record the pulse count for each press and whether playback volume changed. Leave audio routes alone and omit device identifiers, raw logs and audio when sharing results in #6.
