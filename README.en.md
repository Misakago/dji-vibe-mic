# dji-vibe-mic<img align="right" width="40" src="Docs/Icon.png" alt="Black transmitter with a brushed silver DJI plate and a blue status light">

<sub>**English** · [简体中文](README.zh-Hans.md) · [繁體中文](README.zh-Hant.md) · [日本語](README.ja.md) · [한국어](README.ko.md)</sub>

**One button. Three actions. Any app.** Dictate, send and undo with the pairing button on your DJI Mic.

<a id="install"></a>

```sh
brew install --cask misakago/tap/dji-vibe-mic
```

<details>
<summary>Apple silicon · macOS 26+ · Setup</summary>

[Homebrew](https://brew.sh/) · current Apple Command Line Tools (`xcode-select --install`).

Homebrew builds and signs the app locally without Apple notarization. Approve the virtual mic installation when macOS asks. The app opens on first install.

</details>

[Pair](#setup) · [Codex setup](#codex) · [Update or remove](#update)

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/en/Menu-dark.png"><img src="Docs/Screenshots/en/Menu.png" width="34.28%" alt="Menu bar shortcuts and controls"></picture>&nbsp;&nbsp;&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/en/Selector-dark.gif"><img src="Docs/Screenshots/en/Selector.gif" width="58.72%" alt="Choose Dictate on the first beat, press once to stop, then reopen the selector and choose Send on the second beat."></picture>
</p>

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/en/Device-dark.png"><img src="Docs/Screenshots/en/Device.png" width="31%" alt="Device, permissions, dictation input and updates"></picture>&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/en/Shortcuts-dark.png"><img src="Docs/Screenshots/en/Shortcuts.png" width="31%" alt="Shortcut mappings, highlight colors and beat length"></picture>&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/en/Practice-dark.png"><img src="Docs/Screenshots/en/Practice.png" width="31%" alt="Practice with the 3D transmitter"></picture>
</p>

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/en/Models-dark.png"><img src="Docs/Screenshots/en/Models.png" width="95%" alt="DJI Mic Mini · Mini 2 · Mini 2S · Mic · Mic 2 · Mic 3"></picture>
</p>

<p align="center"><sub>Preview data. The six models in Practice have different levels of hardware support.</sub></p>

<details>
<summary>Calibration and Codex setup screenshots</summary>

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/en/Calibration-dark.png"><img src="Docs/Screenshots/en/Calibration.png" width="44.62%" alt="Bluetooth calibration preview with simulated button reports"></picture>&nbsp;&nbsp;&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/en/Guide-dark.png"><img src="Docs/Screenshots/en/Guide.png" width="48.38%" alt="Setup guide showing the virtual microphone and the single-tap shortcut"></picture>
</p>

</details>

**Dictate ⌃⌥D · Send ↩ · Undo ⌘Z**

Press once to open the selector. Press again on the highlighted action or wait to cancel. **During Codex dictation, press once to stop.** Rapid double presses can switch the original Mic Mini into receiver mode.

<a id="setup"></a>
## First use

In **Device**, allow **Accessibility** to send shortcuts. Use **Practice** to try the button without sending anything.

- **Bluetooth · Mic Mini** — Hold the pairing button for 2 seconds, connect in macOS Bluetooth settings and allow Bluetooth. Complete the six prompts in **Practice → Calibrate** and save. Calibration accounts for the delay between your press and the Bluetooth report.
- **Receiver** — Pair the transmitter with the receiver, then plug the **receiver** into your Mac via USB. Allow Input Monitoring for buttons and Microphone for audio. Receiver Only skips calibration. With experimental receivers, press the physical button in Practice after each connection.
- **Direct USB dictation (experimental)** — In **Device**, choose **Receiver Only** and enable **Use USB microphone directly**. In your dictation app select the displayed receiver (e.g. Wireless Mic Rx) and match its toggle shortcut to **Dictate**. No virtual driver is required. Press once to start and once to stop. Changing connections or disabling direct input restores your saved shortcut mode. [Test on Mic Mini 2 and Mobile RX](Docs/DirectUSB.md).

<details>
<summary>Beat order, Dictation Only and calibration</summary>

| Default beat | Shortcut | Action |
| --- | --- | --- |
| Beat 1 | ⌃⌥D | Start dictation. Press once to stop. |
| Beat 2 | Return ↩ | Send, insert a line break or confirm, depending on the active app. |
| Beat 3 | ⌘Z | Undo the editor’s last operation. |

To record a shortcut such as **fn ×2**, tap the same modifier twice on your keyboard. Keep using the mic button as usual.

The default is **Dictate → Send → Undo**. Choose any order in **Shortcuts → Beat order**. Upgrading keeps your current order. Shortcuts stay with their actions.

**Shortcuts → Dictation Only** is optional and off by default. Press once to start and once to stop. This skips the selector, Send, Undo and beat calibration. Avoid rapid double presses in either mode.

**Calibrate for the Bluetooth menu.** Return to the app to open **Practice → Calibrate…** automatically. If the app is in the background, press the pairing button once to open the guide. Make six prompted selections. For each one, press and release, then press again near the middle of the highlight. On the last prompt, press once and let the selector disappear. Click **Use This Timing**. Leaving early keeps Bluetooth shortcuts disabled.

[DJI pairing guide](https://repair.dji.com/help/content?customId=01700007737&spaceId=17&re=CN&lang=zh-CN&documentType=&paperDocType=ARTICLE) · [Bluetooth](Docs/Calibration.md)

</details>

<a id="codex"></a>
### Set up Codex

DJI Mic → **dji-vibe-mic** → global dictation → cursor. Your client handles speech recognition (ASR) and inserts the text. Open **Device → Set Up Codex ↗**, then **Voice** in the [ChatGPT](https://help.openai.com/en/articles/20001276-moving-to-the-new-chatgpt-desktop-app) desktop app.

1. Under **General → Microphone**, select **dji-vibe-mic (Virtual)**. This sets the mic for both dictation and voice chat in ChatGPT. Keep your usual macOS input.
2. Under **Dictation → Global dictation**, set the indented **Single-tap shortcut** to **⌃⌥D** (Control + Option + D). Press once to start and again to stop. Leave **Dictation in ChatGPT** and the hold-to-talk shortcut unchanged.

In dji-vibe-mic, check that **Shortcuts → Dictate** also shows **⌃⌥D**.

Try **Test Dictation** with Settings in front. Then focus a blank document before using the button. Return follows the active app’s behavior.

**Privacy** · Audio flows only while a client reads the virtual mic. This app never saves or uploads audio, reads text or switches your default input.

## Hardware and community

[Contribute](CONTRIBUTING.md) · [Interaction guide · macOS × DJI Mic Mini](Docs/Interaction.md)

**Mic Mini** is the reference model. **Mini 2** has experimental Bluetooth support. **Mini 2S, Mic, Mic 2 and Mic 3** can try the Mini protocol on compatible interfaces. Button and audio support still need hardware testing.

- [More DJI microphones](https://github.com/Misakago/dji-vibe-mic/issues/5) · Test one transmitter in Practice. Share the model, firmware, connection type, button, audio and reconnect results. Issues and pull requests are welcome. Please omit recordings and device identifiers.
- **Windows 11** · This project currently ships for macOS only. Help test the original Mic Mini with a [USB receiver](https://github.com/Misakago/dji-vibe-mic/issues/6) or over [direct Bluetooth](https://github.com/Misakago/dji-vibe-mic/issues/7). Two open-source forks explore receiver support on Windows — [HYAIPE](https://github.com/HYAIPE/dji-viber-mic/tree/4e1697301d8779942a7da21e3fe2fc1d74ae74ac) and [AugmentedCamel](https://github.com/AugmentedCamel/dji-vibe-mic/tree/4530602bc5ab2fd95d5ce81c6d7599c9c981176a/Windows). We’d love to have [@2217173240](https://github.com/2217173240) and other contributors help bring dji-vibe-mic to Windows.

[Mac test results](Docs/Verification.md) · [Hardware checklist](Docs/Hardware.md)

<a id="update"></a>
## Update or uninstall

The app checks daily. Choose **Device → Software Update → Update** or use Homebrew.

```sh
brew upgrade --cask dji-vibe-mic
```

Stop dictation and choose a different input in the dictation client. Uninstalling removes the app, login item and virtual input, keeping preferences.

```sh
brew uninstall --cask dji-vibe-mic
```

Use `brew uninstall --cask --zap dji-vibe-mic` to remove preferences too. macOS may continue listing the old device until the next restart.

<a id="repair"></a>
## Repair the dictation input

| Status in Device | What to do |
| --- | --- |
| dji-vibe-mic | Check that the client has selected dji-vibe-mic. |
| In use · Silent | Check the pause state, transmitter connection and receiver permissions. |
| Not loaded or Reload pending | The plug-in is installed. Stop playback, calls and recordings. Choose **Restart Audio…** and approve the brief interruption to audio in all apps, or restart your Mac later. No reinstall is needed. |
| Missing, Damaged or Version mismatch | Stop dictation, run `brew reinstall --cask misakago/tap/dji-vibe-mic` and click Check Again. |
| Unavailable | Click Check Again. If still unavailable, see [troubleshooting](Docs/Hardware.md). |

<details>
<summary>Diagnostics and sound output</summary>

In **Device → Diagnostics**, check the button source and the virtual mic signal. If the keyboard shortcut works but the button fails, exit Practice and check Accessibility and calibration.

**Device → Global dictation → Test Dictation** starts real global dictation. Keep the settings window active and gently tap the mic. The three checks look for a new Codex dictation bar, Core Audio confirming that Codex is using **dji-vibe-mic**, and a signal written to that input. They cannot verify the transcript. Your dictation client processes the audio.

The test leaves existing sessions alone. With permission, it can send ⌃⌥D or another Control–Option–letter shortcut. Otherwise, follow the keyboard prompt. Keep Settings in front. After about three seconds, or when you click **Stop Test**, the app checks that the same recording is active before sending the toggle once. It waits for the bar to disappear and Codex to release its input. If the stop is unconfirmed, use the shortcut only if dictation is still active.

**Bluetooth sound protection** is on by default. Even a short alert played through DJI can interrupt button reports. When macOS switches to DJI on connection, the app tries to restore your previous sound and alert outputs separately. If DJI was already selected at launch or your headphones are gone, check **Device → Sound Settings…** and choose a safe output. The app never guesses a speaker. To use another audio manager, turn off **Device → Diagnostics… → Protect Sound Output**.

</details>

<details>
<summary>Build from source</summary>

Run `./Scripts/build.sh` from the repository root. This builds both components without installing anything system-wide. To install the resulting build, run the following command.

```sh
./build/Delivery.noindex/Deploy install /Applications "$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
```

Remove a source build with `./build/Delivery.noindex/Deploy remove-source /Applications`. Manage Homebrew installations through Homebrew. Building requires neither Blender nor a separate codec download. See [testing and distribution](Docs/Distribution.md).

Run `./Scripts/verify.sh --full` in a Git checkout on your Mac to test the app, driver and installer locally.

</details>

## License and credits

**Independent open-source project.** No affiliation with or endorsement by DJI, OpenAI or Apple.

Original code is [MIT licensed](LICENSE). The app bundles [Google liblc3](Vendor/liblc3/UPSTREAM.txt) with its [Apache 2.0 license](Vendor/liblc3/LICENSE). The DJI plate on the icon and 3D model identifies the supported hardware. The MIT license does not cover third-party trademarks. All marks belong to their respective owners.

- Protocol and receiver references include [MicFlow](https://github.com/Lucas-learner/MicFlow) · [dji-mic-mini](https://github.com/josh-vincent/dji-mic-mini) · [mickey](https://github.com/shaanguan/mickey).
- Receiver research by [taka-stack](https://github.com/Misakago/dji-vibe-mic/pull/1) · [JosssphZhou](https://github.com/JosssphZhou/dji-vibe-mic/tree/19999a68efb7a3e627e7ffb2cd94dfa71f75ffc3) · [Mic Control](https://miccontrol.app/blog/dji-receivers-same-usb-id/)
- DJI Mic Mini 2 · [John15263](https://github.com/John15263/dji-vibe-mic/commit/eefa84fb1ba849228d4b52cfe9f49ecfa65455fb) · [bruiselea](https://github.com/bruiselea/dji-vibe-mic-mini2/blob/a76c1f260e905130b96c496f134266059bac19c8/Docs/Mini2.ja.md)
- Thanks to [qzz0518](https://github.com/Misakago/dji-vibe-mic/pull/4) for diagnosing the Homebrew build issue with full Xcode.
