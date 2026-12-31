# One interaction model · 统一交互规范

**Reference: macOS with the first-generation DJI Mic Mini.** Windows and other transmitters should feel familiar on the first press. Use native controls, permissions and shortcuts. Preserve what the user does, sees and can cancel. A prototype may cover a subset. Clearly mark unavailable features and keep them disabled.

**以 macOS 上的一代 DJI Mic Mini 为准。** 平台可以适配系统控件、权限和快捷键。用户的操作步骤、反馈、默认行为和取消方式保持一致。实验版可先做子集，未实现的功能应标明并禁用。

| Scenario / 场景 | Acceptance / 验收 |
| --- | --- |
| Setup / 初次使用 | Device → Practice → Shortcuts. Distinguish connected, button verified and audio verified. 连接、实体按键、音频分别确认。 |
| Practice / 试按 | One accepted physical press and release gives one visible pulse. Preview never verifies hardware. Neither path sends keys. 实体短按松开只亮一次，预览不算实测，均不发键。 |
| Idle / 空闲 | A short press opens the selector. Confirm with a second press inside the visible beat. Timeout or a gap does nothing. 首按唤起，亮起时再按确认，超时或空档不执行。 |
| Actions / 动作 | Dictate → Send → Undo by default. Reorder without moving bindings. One confirmation produces at most one action. 默认听写、发送、撤销，改顺序仍保留动作绑定。禁止按次数另设语义、自动重发或删除文本。 |
| Listening / 听写中 | One press stops a verified active session. Never guess from an unrelated mic or window. 已确认的本次听写单击停止，状态不明时禁止猜测。 |
| Dictation Only / 仅使用听写 | Off by default. One press starts, one stops. Skip selector, Send, Undo and beat calibration. 默认关闭，开启后一按开始、再按停止，跳过菜单、发送、撤销和节拍校准。 |
| Timing / 节奏 | Share a monotonic schedule for highlighting and recognition. USB skips calibration. Bluetooth menu uses the saved calibration. 高亮与判定共用时间表，蓝牙菜单使用已保存的校准，接收器免校准。 |
| Interruptions / 中断 | Cancel pending input on disconnect, handover, mode or focus change, stale reports or intervening activity. Balance held keys. 取消待执行动作并释放已按下的键，重连就绪后首次有效短按只响应一次。 |
| Audio / 音频 | Preserve default devices and playback. No fallback to another mic. Silence on source loss. 保持系统音频设置，断开后静音，禁止借用其他麦克风。 |

A native tray, menu bar, different shortcut chord or transport adapter is fine. A press-count menu, fourth beat, automatic Enter retry or new default requires a shared design proposal before implementation. Document constraints such as firmware mode switching. Offer the existing Dictation Only option when applicable.

系统托盘、菜单栏、快捷键组合与硬件适配层可因平台而异。计次菜单、第四拍、自动重发或默认行为变化须先通过统一设计讨论。固件快速双击会切换模式时，提示避免连按，可推荐已有的「仅使用听写」。

## Replay and evidence / 回放与证据

1. [Receiver cases](../Tests/ReceiverPractice) cover physical input edges and Practice pulses. The C# sample only validates edges and release timing. Compare your actual callbacks with `practiceMs`.
2. [Selector cases](../Tests/Interaction/selector.json) exercise [production Swift](../Tests/RemoteCoreTests/SelectorParityTests.swift). Use normal USB timing with a ready device. Press at 0 ms, release at 1 ms. Resolve due timers before each subsequent event. If present, press at `secondDownMs`, interrupt immediately if requested, then release after `holdMs` (default 1 ms). Drain timers. Compare the entire output with the single expected action or no action. Order IDs 1, 2, 3 mean Dictate, Send, Undo. Bluetooth uses [BeatTiming](../Sources/RemoteCore/Gestures.swift) with its own latency compensation.
3. For a new adapter, replay the applicable cases through its own recognizer. Include a short screen recording with synthetic content or a written sequence showing the highlight and outcome. Check all paces, reordered beats, focus loss and reconnect. Use [hardware checks](Hardware.md) for actual devices.

提交时写明基准行为、目标平台实测结果和未验证项。先跑接收器与菜单回放，再分别验证高亮、节奏、调序、失焦和重连。只需文字记录，禁止附上录音、转写文本、设备唯一标识、原始数据包或完整日志。合成测试不能证明真机支持。
