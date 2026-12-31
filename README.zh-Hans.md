# dji-vibe-mic<img align="right" width="40" src="Docs/Icon.png" alt="黑色发射器、银色 DJI 铭牌和蓝色指示灯">

<sub>[English](README.md) · **简体中文** · [繁體中文](README.zh-Hant.md) · [日本語](README.ja.md) · [한국어](README.ko.md)</sub>

**一个按钮。三个动作。任意软件。** 用 DJI Mic 配对键听写、发送、撤销。

<a id="install"></a>

```sh
brew install --cask misakago/tap/dji-vibe-mic
```

<details>
<summary>Apple 芯片 · macOS 26+ · 安装</summary>

[Homebrew](https://brew.sh/) · 最新 Apple 命令行工具（`xcode-select --install`）。

Homebrew 在本机编译并签名。按系统提示授权安装虚拟麦克风，首次安装后应用自动打开。当前版本未经 Apple 公证。

</details>

[连接设备](#setup) · [配置 Codex](#codex) · [更新与卸载](#update)

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/Menu-dark.png"><img src="Docs/Screenshots/Menu.png" width="32.96%" alt="菜单栏的快捷键与底栏控制"></picture>&nbsp;&nbsp;&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/Selector-dark.gif"><img src="Docs/Screenshots/Selector.gif" width="60.04%" alt="第一拍选听写，短按一次结束。重新唤醒，第二拍选发送。"></picture>
</p>

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/Device-dark.png"><img src="Docs/Screenshots/Device.png" width="31%" alt="设备、权限、虚拟麦克风和软件更新"></picture>&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/Shortcuts-dark.png"><img src="Docs/Screenshots/Shortcuts.png" width="31%" alt="三组快捷键、高亮颜色与每拍时长"></picture>&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/Practice-dark.png"><img src="Docs/Screenshots/Practice.png" width="31%" alt="用三维发射器试按"></picture>
</p>

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/en/Models-dark.png"><img src="Docs/Screenshots/en/Models.png" width="95%" alt="DJI Mic Mini · Mini 2 · Mini 2S · Mic · Mic 2 · Mic 3"></picture>
</p>

<p align="center"><sub>界面使用示例数据。试按可预览六款机型，实际支持情况见下文。</sub></p>

<details>
<summary>校准与 Codex 配置图解</summary>

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/Calibration-dark.png"><img src="Docs/Screenshots/Calibration.png" width="44.62%" alt="查看蓝牙校准界面（使用模拟按键报告）"></picture>&nbsp;&nbsp;&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/Guide-dark.png"><img src="Docs/Screenshots/Guide.png" width="48.38%" alt="配置指引中的虚拟麦克风与单击快捷键"></picture>
</p>

</details>

**听写 ⌃⌥D · 发送 ↩ · 撤销 ⌘Z**

按一下唤醒胶囊，目标亮起时再按一下确认。等胶囊消失即可取消。**Codex 听写中，按一下直接结束。** 避免快速双击，一代 Mic Mini 固件可能切换到接收器模式。

<a id="setup"></a>
## 第一次使用

在「设备」页允许「辅助功能」，用于发送快捷键。「试按」只演示操作，不发送快捷键。

- **蓝牙直连一代 Mic Mini** · 长按配对键 2 秒，在 macOS 蓝牙设置里连接并允许应用访问蓝牙。进入「试按 → 校准」，完成六次选择并保存，用来补偿按下按钮到 Mac 收到信号之间的延迟。
- **接收器** · 发射器先和接收器对频，再用 USB 将**接收器**接入 Mac。按键需「输入监控」，收音需「麦克风」。选「仅接收器」可跳过校准。实验性接收器每次连接后，先在「试按」中短按一次实体配对键。

<details>
<summary>节拍顺序、仅听写与校准</summary>

| 默认节拍 | 快捷键 | 操作 |
| --- | --- | --- |
| 第一拍 | ⌃⌥D | 开始听写，听写中短按一次结束 |
| 第二拍 | Return ↩ | 当前应用决定是发送、换行还是确认 |
| 第三拍 | ⌘Z | 撤销编辑器的上一步操作 |

要录制 **fn ×2** 这类快捷键，请在键盘上连按两次同一个修饰键。麦克风配对键仍按原方式操作。

默认顺序为**听写 → 发送 → 撤销**。在「快捷键 → 节拍顺序」可选任意排列。升级时保留原顺序，调整顺序不会改变动作绑定的快捷键。

**快捷键 → 仅使用听写** 默认关闭。开启后，短按一次开始，再按一次结束。此模式隐藏胶囊、发送和撤销，无需节拍校准。两种模式下都请避免快速双击。

**首次使用蓝牙胶囊菜单必须校准。** 回到应用会自动进入「试按 → 校准…」。若应用在后台，短按一次配对键打开引导。按提示选六次，每次先短按并完全松开，等目标高亮到中段再按一下。最后一轮只唤醒，等选择条自行消失。点「使用此节奏」保存。中途退出不会启用蓝牙快捷键。

[DJI 的说明](https://repair.dji.com/help/content?customId=01700007737&spaceId=17&re=CN&lang=zh-CN&documentType=&paperDocType=ARTICLE) · [Bluetooth](Docs/Calibration.md)

</details>

<a id="codex"></a>
### 配置 Codex

DJI Mic 收音 → **dji-vibe-mic** 转发 → 听写客户端识别语音（ASR）并写入光标处。点「设备 → 配置 Codex ↗」，在 [ChatGPT](https://help.openai.com/zh-hans-cn/articles/20001276-moving-to-the-new-chatgpt-desktop-app) 桌面端设置中选择「语音」。

1. 在 **常规 → 麦克风** 中选择 **dji-vibe-mic (Virtual)**。这项设置同时用于 ChatGPT 听写和语音聊天。无需更改 macOS 默认输入。
2. 找到 **听写 → 全局听写 → 单击快捷键**，点击这一行右侧的按钮，录入 **⌃⌥D**（Control + Option + D）。轻按一次开始，再按一次停止。上方的「ChatGPT 语音输入」和按住说话的快捷键都可以保持原样。

回到 dji-vibe-mic，确认「快捷键 → 听写」也是 **⌃⌥D**。

保持设置窗口在前，点「测试听写」。再把光标放进空白文稿试用。发送键模拟回车，实际是发送还是换行取决于当前应用。

**隐私** · 仅当有应用读取虚拟麦克风时才处理音频。本应用不保存或上传音频，不读取文本，不切换系统默认输入。

## 机型支持与社区共建

[参与共建](CONTRIBUTING.md) · [统一交互规范 · macOS × DJI Mic Mini](Docs/Interaction.md)

**Mic Mini 一代**是基准机型。**Mini 2** 蓝牙直连为实验性支持。**Mini 2S、Mic、Mic 2、Mic 3** 可通过兼容接口尝试 Mini 协议，按键和收音仍待真机验证。

- [更多 DJI 麦克风](https://github.com/Misakago/dji-vibe-mic/issues/5) · 请只连一枚发射器，在「试按」中测试。欢迎提 Issue 或 PR，注明型号、固件、连接方式，以及实体按键、收音、重连的结果。请勿附上录音或设备标识。
- **Windows 11** · 本项目目前仅发布 macOS 版。欢迎用一代 Mic Mini 测试 [USB 接收器](https://github.com/Misakago/dji-vibe-mic/issues/6)或[蓝牙直连](https://github.com/Misakago/dji-vibe-mic/issues/7)。接收器方案可参考 [HYAIPE](https://github.com/HYAIPE/dji-viber-mic/tree/4e1697301d8779942a7da21e3fe2fc1d74ae74ac) 和 [AugmentedCamel](https://github.com/AugmentedCamel/dji-vibe-mic/tree/4530602bc5ab2fd95d5ce81c6d7599c9c981176a/Windows) 的开源 fork。邀请 [@2217173240](https://github.com/2217173240) 和社区伙伴一起开发 Windows 版。

[本机验证](Docs/Verification.md) · [真机验收](Docs/Hardware.md) · [硬件对照](Docs/HardwareFamily.md) · [回归与音频测试](Docs/Validation.md)

<a id="update"></a>
## 更新与卸载

每天自动检查。可在「设备 → 软件更新」点「更新」，也可用 Homebrew 更新。

```sh
brew upgrade --cask dji-vibe-mic
```

卸载前先结束听写，在听写客户端中选择其他输入。以下命令移除应用、登录项和虚拟麦克风，并保留个人偏好以便重装。

```sh
brew uninstall --cask dji-vibe-mic
```

若同时要清除偏好，改用 `brew uninstall --cask --zap dji-vibe-mic`。系统可能在下次启动后才移除音频设备列表中的旧条目。

<a id="repair"></a>
## 修复虚拟麦克风

| 设备页状态 | 建议 |
| --- | --- |
| dji-vibe-mic | 已加载。确认在听写客户端中选择了「dji-vibe-mic」。 |
| 读取中 · 静音 | 检查监听是否暂停、发射器连接或 接收器权限。 |
| 待加载、待重新加载 | 无需重装。先停止播放、通话和录音，再点「重启音频…」。确认并授权后，所有应用的声音会短暂中断。也可以稍后重启 Mac。 |
| 组件缺失、损坏、版本不匹配 | 结束听写，执行 `brew reinstall --cask misakago/tap/dji-vibe-mic`，再点「重新检查」。 |
| 不可用 | 先点「重新检查」。若仍未恢复，查看[排查步骤](Docs/Hardware.md)。 |

<details>
<summary>诊断与声音输出</summary>

打开「设备 → 诊断」查看按键来源和虚拟麦克风电平。若键盘快捷键正常、实体键无效，先退出试按，再检查辅助功能权限和校准状态。

**设备 → 全局听写 → 测试听写** 会启动真实的全局听写。保持设置窗口在前，轻触麦克风即可。依次检查 Codex 听写条是否出现、Core Audio 能否确认 Codex 在读取「dji-vibe-mic」、写入该设备的音频是否有电平。声音由听写客户端处理，测试不检查转写文字。

已有听写或录音时不会发键。授权后可自动测试 ⌃⌥D 等 Control–Option–字母组合，其他情况按提示用键盘测试。请保持设置窗口在前。约 3 秒后或点「结束测试」时，应用会确认仍是本次录音，再发一次快捷键，并等待听写条消失、Codex 释放输入。若未确认结束，请先看听写条，仅在仍在听写时按一次快捷键。

**默认开启声音输出保护。** 即使只有一声提示音通过 DJI 播放，也可能中断按键上报。连接时若 macOS 把输出切到 DJI，应用会尝试分别恢复之前的声音和提示音输出。若启动时已经选中了 DJI，或原来的耳机已断开，可在「设备 → 声音设置…」选择合适的设备。应用不会自行改用扬声器兜底。使用其他音频管理工具时，可在「设备 → 诊断…」关闭「保护声音输出」。

</details>

<details>
<summary>从源码构建</summary>

在仓库根目录运行 `./Scripts/build.sh`。仅构建不会安装系统组件。要安装编译好的应用和驱动，请执行下面的命令。

```sh
./build/Delivery.noindex/Deploy install /Applications "$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
```

本地源码安装可用 `./build/Delivery.noindex/Deploy remove-source /Applications` 卸载。Homebrew 安装请始终用 Homebrew 管理。构建无需下载额外的编解码库，也不要求安装 Blender。参见[测试与发布](Docs/Distribution.md)。

在本机的 Git 工作副本中运行 `./Scripts/verify.sh --full`，可完整测试应用、驱动和安装流程。

</details>

## 许可与参考

**独立第三方开源项目**，与 DJI、OpenAI 或 Apple 无隶属、合作或背书关系。

原创代码按 [MIT](LICENSE) 发布。编解码使用 [Google liblc3](Vendor/liblc3/UPSTREAM.txt)，随应用附带 [Apache 2.0 许可](Vendor/liblc3/LICENSE)。图标和三维模型上的 DJI 铭牌用于辨认所支持的硬件。商标归各自权利人所有，不在本项目 MIT 许可范围内。

- 协议与接收器参考 [MicFlow](https://github.com/Lucas-learner/MicFlow) · [dji-mic-mini](https://github.com/josh-vincent/dji-mic-mini) · [mickey](https://github.com/shaanguan/mickey)。
- 接收器研究致谢 [taka-stack](https://github.com/Misakago/dji-vibe-mic/pull/1) · [JosssphZhou](https://github.com/JosssphZhou/dji-vibe-mic/tree/19999a68efb7a3e627e7ffb2cd94dfa71f75ffc3) · [Mic Control](https://miccontrol.app/blog/dji-receivers-same-usb-id/)
- DJI Mic Mini 2 · [John15263](https://github.com/John15263/dji-vibe-mic/commit/eefa84fb1ba849228d4b52cfe9f49ecfa65455fb) · [bruiselea](https://github.com/bruiselea/dji-vibe-mic-mini2/blob/a76c1f260e905130b96c496f134266059bac19c8/Docs/Mini2.ja.md)
- 感谢 [qzz0518](https://github.com/Misakago/dji-vibe-mic/pull/4) 定位使用完整版 Xcode 时的 Homebrew 编译问题。
