# Contributing · 参与共建

Start with the [macOS Mic Mini interaction guide](Docs/Interaction.md). **All platforms and models share one product design.** Choose the smallest useful change and link its issue. English and Chinese are welcome.

先看[统一交互规范](Docs/Interaction.md)。所有平台和机型以 macOS 一代 Mic Mini 为基准。先在相关议题说明计划，再提交小范围改动。欢迎中英文反馈。

| PR base / 目标分支 | Scope / 适用范围 | Example fork branch / 示例 |
| --- | --- | --- |
| [main](https://github.com/Misakago/dji-vibe-mic/tree/main) | Stable macOS, shared protocols, tests, docs and fixes / 稳定版、公共逻辑、测试、文档和修复 | `fix/receiver-reconnect` |
| [windows](https://github.com/Misakago/dji-vibe-mic/tree/windows) | Windows-specific prototypes / Windows 专属实验 | `windows/usb-practice` |
| [hardware](https://github.com/Misakago/dji-vibe-mic/tree/hardware) | Experimental device adapters / 新机型与连接实验 | `device/mini-2s-usb` |

Use short-lived branches in your fork. For Windows plus a new device, send the shared fixture to main first, then the platform adapter to windows. Keep device quirks behind a capability check. Existing PRs can retain their base. Select the base explicitly in GitHub.

在个人 fork 创建短期分支，开 PR 时手动选择目标。跨平台新设备先向 main 提交公共样例，再向 windows 提交平台适配。设备差异用能力检测隔离。已有 PR 可沿用原目标。

## Coding agents / 编码助手

Start from [AGENTS.md](AGENTS.md). Give the agent the issue, target branch, device, connection path and a concrete expected outcome. Review the diff and actual test output before submitting. If a tool does not load repository instructions automatically, ask it to read the file explicitly.

请先让编码助手读取仓库根目录的 AGENTS.md，说明议题、目标分支、机型、连接方式和预期行为。提交前核对改动和真实测试输出，不要把模拟回放写成真机结论。

## Pick a task / 从这里开始

- [Device reports #5](https://github.com/Misakago/dji-vibe-mic/issues/5) · [Windows USB #6](https://github.com/Misakago/dji-vibe-mic/issues/6) · [Windows Bluetooth #7](https://github.com/Misakago/dji-vibe-mic/issues/7)
- No code needed. In Practice, record the first physical press after reconnect, then report audio separately. Use one transmitter and a blank local document. No live Send tests. 无需写代码，试按后分开报告按键与音频，勿在聊天窗口测试发送。
- [Open a report or propose a change](https://github.com/Misakago/dji-vibe-mic/issues/new/choose). Keep discussion respectful. Remove personal data, audio, transcripts, device identifiers, packets and raw logs. 请友善讨论，隐去个人信息与设备标识，不上传录音、转写、数据包和完整日志。

## Before review / 提交前

Run the relevant checks and list skipped tests. CI runs the Linux and Windows examples. macOS and physical hardware checks stay local.

按改动范围执行测试，注明跳过的项目。云端运行 Linux 和 Windows 检查，Mac 与真机在本地验证。

```sh
# Linux, Swift 6.2+
./Scripts/test-core-linux.sh
# Windows or other .NET 10 hosts
dotnet run --file Tests/ReceiverPractice/CheckReports.cs -- Tests/ReceiverPractice/cases.json
# macOS 26+, Swift 6.2+
swift test --disable-keychain --no-parallel
bash Scripts/test-buffer.sh
```

Maintainers sync main into each integration branch before promotion. Review one feature at a time with a PR back to main, preserving authorship and excluding unrelated experiments. Require CI, relevant local tests and [device evidence](Docs/Hardware.md) before claiming support. Release only from main. Never force-reset shared branches.

维护者在合回主线前先同步 main。按功能独立提 PR，保留作者信息，避开无关实验。检查自动测试、本地测试和真机证据后再标注支持。仅从 main 发布，共享分支禁止强制重置。
