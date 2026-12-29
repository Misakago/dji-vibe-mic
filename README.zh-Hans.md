# dji-vibe-mic

<img align="right" width="10%" src="Docs/Icon.png" alt="黑色发射器、银色 DJI 铭牌和蓝色指示灯">

[English](README.md) · **简体中文** · [日本語](README.ja.md) · [한국어](README.ko.md)

**一个按钮。三个动作。任意软件。**

用一代 DJI Mic Mini 的配对键，在 Codex 或当前输入框分段口述、撤销和发送。DJI 收音，桌面端的全局听写负责转写，编辑交给当前应用。这个菜单栏工具只做连接。

**独立第三方开源项目**，与 DJI、OpenAI 或 Apple 无隶属、合作或背书关系。

https://github.com/user-attachments/assets/1b10bcca-ff15-4549-ba05-64ffce648a0a

[安装](#install) · [连接设备](#setup) · [配置 Codex](#codex) · [更新与卸载](#update)

| 按键 | 快捷键 | 操作 |
| --- | --- | --- |
| 单击 | ⌃⌥D | 开始听写，再单击结束 |
| 双击 | Return ↩ | 当前应用决定是发送、换行还是确认 |
| 三击 | ⌘Z | 撤销编辑器的上一步操作 |

**首代发射器和 USB 接收器尚待实机验证。** 请先在「试按」和空白本地文稿中确认节奏。漏报整个第三击对软件不可见，可能被判为双击。

**DJI Mic Mini 2S 仅支持 USB 接收器路径（experimental, untested on hardware）。** Bluetooth 仍只支持一代。

[本机验证](Docs/Verification.md) · [真机验收](Docs/Hardware.md)

<a id="install"></a>
## 用 Homebrew 安装

需要搭载 Apple 芯片的 Mac、macOS 26 或更高版本，以及安装在标准路径的 [Homebrew](https://brew.sh/)。

```sh
brew install --cask misakago/tap/dji-vibe-mic
```

**新 Mac 只需安装 Apple [命令行工具](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools/)，无需完整 Xcode。** 如果缺少工具，运行 `xcode-select --install`，按系统提示安装完成后再执行上面的命令。若工具过旧，可在「系统设置 → 通用 → 软件更新」中更新。构建需要 Swift 6.2 或更高版本和 macOS 26 或更新的 SDK。

[Homebrew Tap](https://github.com/Misakago/homebrew-tap) 校验对应 Git 标签的源码 SHA256，以普通用户身份在本机编译和签名，安装以下两项。

- `/Applications/dji-vibe-mic.app`
- `/Library/Audio/Plug-Ins/HAL/DictationInput.driver`，提供独立的「听写麦克风」。

首次通过 Homebrew 安装完成后，应用会自动打开「设备」页。以后可从 Finder 或 Spotlight 再次打开。

系统会为写入音频组件请求管理员授权。使用本地临时签名，**尚未进行 Apple 公证**。不需要关闭 Gatekeeper、改变系统安全设置或用 sudo 运行 Homebrew。应用不强制重启音频服务。若首次安装后显示「待加载」，请在方便时重启 Mac。

从旧的本机版本迁移时，先结束听写，再执行同一条安装命令。安装程序会核对原有应用并迁移 `~/Applications` 下的同名副本。旧配置保持不变。若自行复制过应用，请只保留「应用程序」中的一份。系统可能要求为新签名重新授权。

<a id="setup"></a>
## 第一次使用

界面跟随 macOS 的语言偏好，支持简体中文、英语、日语和韩语。四种语言下，系统中的虚拟输入都叫「听写麦克风」。

1. 如果「设备」页显示「启动监听」，点一下即可。先取出一枚发射器，接收器留在盒内。长按配对键约 2 秒，在 macOS 蓝牙设置里连接 DJI Mic Mini，再允许本应用访问蓝牙。
2. 打开「试按」，完全松开后再按下一次，每次约间隔 0.3 秒。试按只显示结果，不发送快捷键。没有设备时也可点按三维麦克风，观察侧键和下方卡片的反馈。
3. 结束「试按」。发射器或接收器连上后，「设备」页才会显示「辅助功能」。需要用实体键发送快捷键时再授权。收起菜单，确认「听写麦克风」显示「待机」。找不到设备时，参见[修复听写麦克风](#repair)。

<a id="codex"></a>
### 配置 Codex

点击 **设备 → 配置 Codex ↗**，[新版 ChatGPT 桌面端](https://help.openai.com/zh-hans-cn/articles/20001276-moving-to-the-new-chatgpt-desktop-app)会打开设置首页，旁边会弹出可拖动的图文指引。请在侧栏手动选择 **语音**，再按下方两步设置。点击「查看截图」可离线对照原图。

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/Guide-dark.png"><img src="Docs/Screenshots/Guide.png" width="380" alt="配置指引中的听写麦克风与单击快捷键"></picture>
</p>

1. 在 **常规 → 麦克风** 中选择 **听写麦克风 (Virtual)**。这项设置同时用于 ChatGPT 听写和语音聊天。保持 macOS 默认输入和输出不变。
2. 找到 **听写 → 全局听写 → 单击快捷键**，点击这一行右侧的按钮，录入 **⌃⌥D**（Control + Option + D）。轻按一次开始，再按一次停止。上方的「ChatGPT 语音输入」和按住说话的快捷键都可以保持原样。

回到 dji-vibe-mic，确认「快捷键 → 单击 · 听写」也是 **⌃⌥D**。更换快捷键时，两处要同步修改。录入时按 Esc 可取消。只在一个听写客户端注册这组按键。

<details>
<summary>查看两处设置的截图（红框标注）</summary>

<img src="Docs/Screenshots/Codex/Microphone.png" width="680" alt="语音设置的麦克风已选中「听写麦克风 (Virtual)」">

<img src="Docs/Screenshots/Codex/SingleTap.png" width="680" alt="全局听写下方的「单击快捷键」已设为 ⌃⌥D">

</details>

### 验证听写

先在「文本编辑」新建空白文稿，按一次 **⌃⌥D**，说几个字，再按一次 **⌃⌥D**。看到文字后，把光标放进 Codex 输入框，换用发射器配对键试一次。

单击开始，口述后再单击结束。等文字出现后再追加下一段。三击撤销，确认内容后再双击发送。撤销粒度由编辑器决定。dji-vibe-mic 不读取文本，也无法判断听写是否已完成插入。

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/Menu-dark.png"><img src="Docs/Screenshots/Menu.png" width="236" alt="菜单栏的快捷键与底栏控制"></picture>
</p>

<table><tr>
<td width="33%" valign="top"><picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/Device-dark.png"><img src="Docs/Screenshots/Device.png" width="320" alt="设备、权限、听写麦克风和软件更新"></picture></td>
<td width="33%" valign="top"><picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/Shortcuts-dark.png"><img src="Docs/Screenshots/Shortcuts.png" width="320" alt="三组快捷键与连击间隔"></picture></td>
<td width="33%" valign="top"><picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/Practice-dark.png"><img src="Docs/Screenshots/Practice.png" width="320" alt="点按三维发射器后高亮三击撤销"></picture></td>
</tr></table>

截图来自原生应用，随 GitHub 外观切换。上图展示暂停菜单、未连接时的设备页和屏幕试按。短片中的连接状态、实体按键动作和 Codex 文稿仅用于演示。

## 音频和隐私

- 蓝牙优先。只要监听开启，连接后就解析配对键状态。只有客户端实际读取虚拟麦克风时才解码或转接音频。最后一位客户端释放后停止声音处理。暂停期间保持静音。
- 蓝牙中断时，若可用且已获授权，自动回退到匹配的 DJI USB 接收器，恢复后优先用蓝牙。两者都不可用时保持静音。发射器和接收器需要已经对频，软件不能替硬件切换配对。
- 蓝牙直连需要蓝牙权限。试按和配置 Codex 都不需要辅助功能权限，图文指引不会读取或点击 ChatGPT 控件。用实体键发送快捷键时，应用通过辅助功能确认焦点并发送按键。只有 USB 按键需要输入监控，只有 USB 音频转接需要本应用的麦克风权限。听写客户端的麦克风权限由 macOS 管理。
- 不主动切换系统默认输入、输出或提示音设备，不启用内置麦克风兜底。虚拟输入可被任何获得权限的音频客户端读取。设备运行状态无法区分具体客户端或听写意图。
- 本应用不保存或上传音频，不读输入框、剪贴板内容或系统键盘输入。听写客户端自行处理音频，识别结果由它写入当前应用。除检查和安装更新外，本应用不主动联网。右键「软件更新」可将匿名诊断摘要复制到本机剪贴板，不会自动发送。

检测到丢包、焦点变化、其他键鼠操作或设备切换时会取消未完成的动作。一个接收器下的多枚发射器可能无法通过 HID 区分，建议只配一枚。更多信息见[协议与实现](Docs/Protocol.md)和[界面检查](Docs/Interface.md)。

<a id="update"></a>
## 更新与卸载

打开「设备 → 软件更新」。应用每天最多自动检查一次正式版，网络失败会退避。点击版本号查看发行说明。手动检查不受间隔限制。发现新版本后点「更新」，等待空闲，应用会通过 Homebrew 更新自身并重新打开。版本不变的健康驱动会保留。驱动需要升级时会事先提示。非 Homebrew 安装可按[上面的步骤迁移](#install)。

也可以只在终端里更新。

```sh
brew upgrade --cask dji-vibe-mic
```

卸载前先结束听写，在听写客户端中选择其他输入。以下命令移除应用、登录项和虚拟麦克风，并保留个人偏好以便重装。

```sh
brew uninstall --cask dji-vibe-mic
```

若同时要清除偏好，改用 `brew uninstall --cask --zap dji-vibe-mic`。系统可能在下次启动后才移除音频设备列表中的旧条目。

<a id="repair"></a>
## 修复听写麦克风

| 设备页状态 | 建议 |
| --- | --- |
| 待机 | 已加载。确认在听写客户端中选择了「听写麦克风」。 |
| 静音 | 检查监听是否暂停、发射器连接或 USB 权限。 |
| 待加载、待重新加载 | 组件已在磁盘上，请在方便时重启 Mac。无需重复安装。 |
| 组件缺失、损坏、版本不匹配 | 结束听写，执行 `brew reinstall --cask misakago/tap/dji-vibe-mic`，再点「重新检查」。 |
| 不可用 | 先点「重新检查」。若仍未恢复，查看[排查步骤](Docs/Hardware.md)。 |

## 从源码构建

在仓库根目录运行 `./Scripts/build.sh`。仅构建不会安装系统组件。要安装编译好的应用和驱动，请执行下面的命令。

```sh
./build/Delivery.noindex/Deploy install /Applications "$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
```

本地源码安装可用 `./build/Delivery.noindex/Deploy remove-source /Applications` 卸载。Homebrew 安装请始终用 Homebrew 管理。构建无需下载额外的编解码库，也不要求安装 Blender。参见[测试与发布](Docs/Distribution.md)。

在本机的 Git 工作副本中运行 `./Scripts/verify.sh --full`，可完整测试应用、驱动和安装流程。

## 许可与参考

原创代码按 [MIT](LICENSE) 发布。编解码使用 [Google liblc3](Vendor/liblc3/UPSTREAM.txt)，随应用附带 [Apache 2.0 许可](Vendor/liblc3/LICENSE)。图标和三维模型上的 DJI 铭牌用于辨认所支持的硬件。商标归各自权利人所有，不在本项目 MIT 许可范围内。

- 协议与接收器参考 [MicFlow](https://github.com/Lucas-learner/MicFlow) · [dji-mic-mini](https://github.com/josh-vincent/dji-mic-mini) · [mickey](https://github.com/shaanguan/mickey)。
- 短片中的拇指取自 [WebXR Input Profiles](https://github.com/immersive-web/webxr-input-profiles/tree/f4992299601614adbfefd398dc8e281556bb7444/packages/assets/profiles/generic-hand)（[MIT © 2019 Amazon](https://github.com/immersive-web/webxr-input-profiles/blob/f4992299601614adbfefd398dc8e281556bb7444/packages/assets/LICENSE.md)），重新摆姿并渲染。演示窗口参考 [codex-web](https://github.com/0xcaff/codex-web) 重新绘制。
- 片尾星空改编自 Vercel 的 [Spiral Galaxy](https://vgpu.sh/examples/spiral-galaxy)（[MIT © 2025 Vercel](https://github.com/vercel-labs/vgpu/blob/main/LICENSE)），参考 [GPT‑6 Astra](https://openai.com/index/gpt-6-astra/)。星点按发射器的三维轮廓聚合。
