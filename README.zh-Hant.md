# dji-vibe-mic<img align="right" width="40" src="Docs/Icon.png" alt="黑色發射器、銀色 DJI 銘牌和藍色指示燈">

<sub>[English](README.md) · [简体中文](README.zh-Hans.md) · **繁體中文** · [日本語](README.ja.md) · [한국어](README.ko.md)</sub>

**一個按鈕。三個動作。任何 App。** 用 DJI Mic 配對鍵聽寫、送出、還原。

<a id="install"></a>

```sh
brew install --cask misakago/tap/dji-vibe-mic
```

<details>
<summary>Apple 晶片 · macOS 26+ · 安裝</summary>

[Homebrew](https://brew.sh/) · 最新 Apple 命令列工具（`xcode-select --install`）。

Homebrew 會在本機編譯並簽署。依系統提示授權安裝虛擬麥克風，首次安裝後 App 會自動開啟。目前版本尚未經 Apple 公證。

</details>

[連接裝置](#setup) · [設定 Codex](#codex) · [更新與移除](#update)

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/zh-Hant/Menu-dark.png"><img src="Docs/Screenshots/zh-Hant/Menu.png" width="32.96%" alt="選單列的快速鍵與底部控制項"></picture>&nbsp;&nbsp;&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/zh-Hant/Selector-dark.gif"><img src="Docs/Screenshots/zh-Hant/Selector.gif" width="60.04%" alt="第一拍選擇聽寫，短按一次結束。再次喚醒後，第二拍選擇送出。"></picture>
</p>

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/zh-Hant/Device-dark.png"><img src="Docs/Screenshots/zh-Hant/Device.png" width="31%" alt="裝置、權限、虛擬麥克風和軟體更新"></picture>&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/zh-Hant/Shortcuts-dark.png"><img src="Docs/Screenshots/zh-Hant/Shortcuts.png" width="31%" alt="三組快速鍵、提示顏色與每拍長度"></picture>&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/zh-Hant/Practice-dark.png"><img src="Docs/Screenshots/zh-Hant/Practice.png" width="31%" alt="用3D 發射器試按"></picture>
</p>

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/en/Models-dark.png"><img src="Docs/Screenshots/en/Models.png" width="95%" alt="DJI Mic Mini · Mini 2 · Mini 2S · Mic · Mic 2 · Mic 3"></picture>
</p>

<p align="center"><sub>畫面使用範例資料。試按可預覽六款機型，實際支援情況請見下方。</sub></p>

<details>
<summary>校正與 Codex 設定圖解</summary>

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/zh-Hant/Calibration-dark.png"><img src="Docs/Screenshots/zh-Hant/Calibration.png" width="44.62%" alt="檢視藍牙校正介面（使用模擬按鍵資料）"></picture>&nbsp;&nbsp;&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/zh-Hant/Guide-dark.png"><img src="Docs/Screenshots/zh-Hant/Guide.png" width="48.38%" alt="設定指南中的虛擬麥克風與單按快速鍵"></picture>
</p>

</details>

**聽寫 ⌃⌥D · 送出 ↩ · 還原 ⌘Z**

按一下喚醒選單，目標亮起時再按一下確認，等待即可取消。**Codex 聽寫中，按一下直接結束。** 請避免快速連按兩下，第一代 Mic Mini 韌體可能會切換到接收器模式。

<a id="setup"></a>
## 第一次使用

在「裝置」頁允許「輔助使用」，以便送出快速鍵。「試按」只示範操作，不會送出快速鍵。

- **藍牙直連第一代 Mic Mini** · 按住配對鍵 2 秒，在 macOS 藍牙設定中連線並允許 App 使用藍牙。進入「試按 → 校正」，完成六次選擇並儲存，以補償按鍵到 Mac 收到訊號的延遲。
- **接收器** · 發射器先與接收器配對，再用 USB 將**接收器**接上 Mac。按鍵需要「輸入監控」，收音需要「麥克風」。選「僅接收器」可略過校正。實驗性接收器每次連線後，請先在「試按」中短按一次實體配對鍵。

<details>
<summary>節拍順序、僅聽寫與校正</summary>

| 預設節拍 | 快速鍵 | 動作 |
| --- | --- | --- |
| 第一拍 | ⌃⌥D | 開始聽寫，聽寫中短按一次結束 |
| 第二拍 | Return ↩ | 送出、換行或確認，視使用中的 App 而定 |
| 第三拍 | ⌘Z | 還原編輯器中的上一個動作 |

若要錄製 **fn ×2** 這類快速鍵，請在鍵盤上連按兩次同一個修飾鍵。麥克風配對鍵的操作方式維持不變。

預設順序為 **聽寫 → 送出 → 還原**。可在「快速鍵 → 節拍順序」調整。升級會保留原有順序。變更順序不會影響各動作的快速鍵。

**快速鍵 → 僅使用聽寫** 預設關閉。開啟後，短按一次開始，再按一次結束。此模式不顯示選單，也不會觸發送出或還原，無須校正節拍。兩種模式都請避免快速連按兩下。

**首次使用藍牙選單時必須校正。** 回到 App 會自動進入「試按 → 校正…」。若 App 在背景執行，短按一次配對鍵即可開啟指南。依照提示選擇六次。每次先短按並完全放開，等目標亮起、進度到一半時再按一下。最後一輪只喚醒選單，等候選單自行消失。按一下「使用此節奏」儲存。若中途離開，藍牙快速鍵仍會停用。

[DJI 的說明](https://repair.dji.com/help/content?customId=01700007737&spaceId=17&re=CN&lang=zh-CN&documentType=&paperDocType=ARTICLE) · [Bluetooth](Docs/Calibration.md)

</details>

<a id="codex"></a>
### 設定 Codex

DJI Mic 收音 → **dji-vibe-mic** 轉送 → 聽寫 App 辨識語音（ASR）並輸入游標所在位置。按「裝置 → 設定 Codex ↗」，在 [ChatGPT](https://help.openai.com/en/articles/20001276-moving-to-the-new-chatgpt-desktop-app) 桌面版設定中選擇「語音」。

1. 在 **一般 → 麥克風** 選擇 **dji-vibe-mic (Virtual)**。這項設定同時適用於 ChatGPT 聽寫和語音聊天。無須更改 macOS 預設輸入。
2. 找到 **聽寫 → 全域聽寫 → 單按快速鍵**，按一下這一列右側的按鈕，設定為 **⌃⌥D**（Control + Option + D）。輕按一次開始，再按一次停止。上方的「ChatGPT 語音輸入」和按住說話的快速鍵都可以維持原樣。

回到 dji-vibe-mic，確認「快速鍵 → 聽寫」也是 **⌃⌥D**。

保持設定視窗在最前方，按「測試聽寫」。再將游標放進空白文件試用。送出鍵模擬 Return，實際送出或換行由目前的 App 決定。

**隱私** · 僅在有 App 讀取虛擬麥克風時處理音訊。本 App 不儲存或上傳音訊、不讀取文字，也不切換系統預設輸入。

## 機型支援與社群協作

[參與共建](CONTRIBUTING.md) · [統一互動規範 · macOS × DJI Mic Mini](Docs/Interaction.md)

**第一代 Mic Mini** 是基準機型。**Mini 2** 藍牙直連為實驗性支援。**Mini 2S、Mic、Mic 2、Mic 3** 可透過相容介面試用 Mini 協定，按鍵與收音仍待實機驗證。

- [更多 DJI 麥克風](https://github.com/Misakago/dji-vibe-mic/issues/5) · 請只連接一枚發射器，在「試按」中測試。歡迎提交 Issue 或 PR，註明機型、韌體、連線方式，以及實體按鍵、收音和重新連線的結果。請勿附上錄音或裝置識別碼。
- **Windows 11** · 本專案目前僅提供 macOS 版。歡迎使用第一代 Mic Mini 測試 [USB 接收器](https://github.com/Misakago/dji-vibe-mic/issues/6)或[藍牙直連](https://github.com/Misakago/dji-vibe-mic/issues/7)。接收器的實作可參考 [HYAIPE](https://github.com/HYAIPE/dji-viber-mic/tree/4e1697301d8779942a7da21e3fe2fc1d74ae74ac) 和 [AugmentedCamel](https://github.com/AugmentedCamel/dji-vibe-mic/tree/4530602bc5ab2fd95d5ce81c6d7599c9c981176a/Windows) 的開源 fork。邀請 [@2217173240](https://github.com/2217173240) 和社群夥伴一起開發 Windows 版。

[本機驗證](Docs/Verification.md) · [實機測試](Docs/Hardware.md) · [硬體比較](Docs/HardwareFamily.md) · [回歸與音訊測試](Docs/Validation.md)

<a id="update"></a>
## 更新與移除

每天自動檢查。可在「裝置 → 軟體更新」按「更新」，也可用 Homebrew 更新。

```sh
brew upgrade --cask dji-vibe-mic
```

移除前請先結束聽寫，在聽寫 App 中改用其他輸入。下列指令會移除 App、登入項目和虛擬麥克風，並保留個人偏好設定，以便重新安裝。

```sh
brew uninstall --cask dji-vibe-mic
```

若要一併清除偏好設定，請改用 `brew uninstall --cask --zap dji-vibe-mic`。舊的音訊裝置可能要等到下次重新啟動 Mac 後才會從清單中消失。

<a id="repair"></a>
## 修復虛擬麥克風

| 裝置頁面的狀態 | 建議 |
| --- | --- |
| dji-vibe-mic | 已載入。請確認已在聽寫 App 中選擇「dji-vibe-mic」。 |
| 讀取中 · 靜音 | 檢查是否暫停監聽、發射器的連線狀態或 接收器權限。 |
| 待載入、待重新載入 | 無須重新安裝。請先停止播放、通話和錄音，再按「重新啟動音訊…」。確認並授權後，所有 App 的聲音會短暫中斷。也可以稍後重新啟動 Mac。 |
| 找不到元件、元件損壞、版本不符 | 結束聽寫，執行 `brew reinstall --cask misakago/tap/dji-vibe-mic`，再按「重新檢查」。 |
| 無法使用 | 先按「重新檢查」。若仍未恢復，請參閱[疑難排解步驟](Docs/Hardware.md)。 |

<details>
<summary>診斷與聲音輸出</summary>

在「裝置 → 診斷」查看按鍵來源與虛擬麥克風電平。若鍵盤快速鍵正常、實體按鍵無效，請先離開試按，再檢查輔助使用權限與校正狀態。

**裝置 → 全域聽寫 → 測試聽寫** 會啟動真正的全域聽寫。請讓設定視窗保持在最前方，輕觸麥克風即可。測試會依序檢查 Codex 聽寫列是否出現、Core Audio 能否確認 Codex 正在讀取「dji-vibe-mic」，以及寫入該裝置的音訊是否有訊號。聲音由聽寫 App 處理，測試不會檢查聽寫文字。

若已有聽寫或錄音進行中，測試不會送出按鍵。授權後可自動測試 ⌃⌥D 等 Control–Option–字母組合，其他情況請依照提示用鍵盤測試。請讓設定視窗保持在最前方。約 3 秒後或按「結束測試」時，App 會確認仍是同一次錄音，再送出一次快速鍵，並等候聽寫列消失、Codex 釋放輸入。若無法確認是否結束，請先查看聽寫列，僅在仍在聽寫時按一次快速鍵。

**聲音輸出保護預設開啟。** 即使只有一聲提示音透過 DJI 播放，也可能中斷按鍵回報。連線時若 macOS 將輸出切換到 DJI，App 會嘗試分別回復先前的聲音和提示音輸出。若啟動時已選擇 DJI，或原本的耳機已中斷連線，請在「裝置 → 聲音設定…」選擇適合的裝置。App 不會自行改用揚聲器。使用其他音訊管理工具時，可在「裝置 → 診斷…」關閉「保護聲音輸出」。

</details>

<details>
<summary>從原始碼編譯</summary>

在儲存庫根目錄執行 `./Scripts/build.sh`。單純編譯不會安裝系統元件。若要安裝編譯好的 App 和驅動程式，請執行下列指令。

```sh
./build/Delivery.noindex/Deploy install /Applications "$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
```

在本機從原始碼安裝的版本可用 `./build/Delivery.noindex/Deploy remove-source /Applications` 移除。透過 Homebrew 安裝的版本請繼續用 Homebrew 管理。編譯無須下載額外的編解碼程式庫，也不需要安裝 Blender。詳見[測試與發佈](Docs/Distribution.md)。

在本機的 Git 工作目錄執行 `./Scripts/verify.sh --full`，可完整測試 App、驅動程式與安裝流程。

</details>

## 授權與參考資料

**獨立第三方開放原始碼專案**，與 DJI、OpenAI 或 Apple 並無隸屬、合作或背書關係。

原創程式碼依 [MIT](LICENSE) 授權。編解碼使用 [Google liblc3](Vendor/liblc3/UPSTREAM.txt)，隨 App 附上 [Apache 2.0 授權條款](Vendor/liblc3/LICENSE)。圖像和 3D 模型上的 DJI 銘牌用於辨識支援的硬體。商標歸各自權利人所有，不在本專案 MIT 授權範圍內。

- 通訊協定與接收器參考 [MicFlow](https://github.com/Lucas-learner/MicFlow) · [dji-mic-mini](https://github.com/josh-vincent/dji-mic-mini) · [mickey](https://github.com/shaanguan/mickey)。
- 接收器研究感謝 [taka-stack](https://github.com/Misakago/dji-vibe-mic/pull/1) · [JosssphZhou](https://github.com/JosssphZhou/dji-vibe-mic/tree/19999a68efb7a3e627e7ffb2cd94dfa71f75ffc3) · [Mic Control](https://miccontrol.app/blog/dji-receivers-same-usb-id/)
- DJI Mic Mini 2 · [John15263](https://github.com/John15263/dji-vibe-mic/commit/eefa84fb1ba849228d4b52cfe9f49ecfa65455fb) · [bruiselea](https://github.com/bruiselea/dji-vibe-mic-mini2/blob/a76c1f260e905130b96c496f134266059bac19c8/Docs/Mini2.ja.md)
- 感謝 [qzz0518](https://github.com/Misakago/dji-vibe-mic/pull/4) 找出使用完整版 Xcode 時的 Homebrew 編譯問題。
