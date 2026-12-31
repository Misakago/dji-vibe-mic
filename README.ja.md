# dji-vibe-mic<img align="right" width="40" src="Docs/Icon.png" alt="銀色の DJI 銘板と青いランプが付いた黒い送信機">

<sub>[English](README.md) · [简体中文](README.zh-Hans.md) · [繁體中文](README.zh-Hant.md) · **日本語** · [한국어](README.ko.md)</sub>

**ボタンはひとつ。操作は3つ。どのアプリでも。** DJI Mic のリンクボタンで音声入力、送信、取り消し。

<a id="install"></a>

```sh
brew install --cask misakago/tap/dji-vibe-mic
```

<details>
<summary>Apple silicon · macOS 26+ · 導入手順</summary>

[Homebrew](https://brew.sh/) · 最新の Apple コマンドラインツール（`xcode-select --install`）。

Homebrew がローカルでビルドし、署名します。仮想マイクのインストールを承認すると、初回はアプリが自動で開きます。Apple の公証は受けていません。

</details>

[接続](#setup) · [Codex の設定](#codex) · [更新と削除](#update)

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ja/Menu-dark.png"><img src="Docs/Screenshots/ja/Menu.png" width="34.28%" alt="メニューバーのショートカットと操作ボタン"></picture>&nbsp;&nbsp;&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ja/Selector-dark.gif"><img src="Docs/Screenshots/ja/Selector.gif" width="58.72%" alt="1 拍目で音声入力を選び、1 回押して終了。もう一度メニューを開き、2 拍目で送信を選びます。"></picture>
</p>

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ja/Device-dark.png"><img src="Docs/Screenshots/ja/Device.png" width="31%" alt="デバイス、権限、仮想マイク、ソフトウェア更新"></picture>&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ja/Shortcuts-dark.png"><img src="Docs/Screenshots/ja/Shortcuts.png" width="31%" alt="ショートカット、ハイライトの色、1 拍の長さ"></picture>&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ja/Practice-dark.png"><img src="Docs/Screenshots/ja/Practice.png" width="31%" alt="3D 送信機で試し押し"></picture>
</p>

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/en/Models-dark.png"><img src="Docs/Screenshots/en/Models.png" width="95%" alt="DJI Mic Mini · Mini 2 · Mini 2S · Mic · Mic 2 · Mic 3"></picture>
</p>

<p align="center"><sub>画面のデータは表示例です。試し押しでプレビューできる 6 機種の対応状況は下記をご覧ください。</sub></p>

<details>
<summary>調整と Codex 設定の画面</summary>

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ja/Calibration-dark.png"><img src="Docs/Screenshots/ja/Calibration.png" width="44.62%" alt="Bluetooth の調整画面（模擬ボタン入力）"></picture>&nbsp;&nbsp;&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ja/Guide-dark.png"><img src="Docs/Screenshots/ja/Guide.png" width="48.38%" alt="仮想マイクとシングルタップのショートカットを示す設定ガイド"></picture>
</p>

</details>

**音声入力 ⌃⌥D · 送信 ↩ · 取り消し ⌘Z**

1 回押してメニューを開き、目的の操作が光ったらもう一度押します。待つとキャンセルできます。**Codex の音声入力中は 1 回で終了します。** 初代 Mic Mini で素早く 2 回押すとレシーバーモードに切り替わることがあります。

<a id="setup"></a>
## 初期設定

「デバイス」でショートカット送信用の「アクセシビリティ」を許可します。「試し押し」ではキーを送信せずに操作を練習できます。

- **初代 Mic Mini の Bluetooth 接続** · リンクボタンを 2 秒間長押しし、macOS の Bluetooth 設定で接続してアプリの Bluetooth 使用を許可します。「試し押し → 調整」で 6 回の選択を完了し、保存します。ボタンを押してから Mac に信号が届くまでの遅れを補正できます。
- **レシーバー** · 送信機とペアリングした**レシーバー**を USB で Mac に接続します。ボタンには入力監視、音声にはマイクの許可が必要です。「レシーバーのみ」では調整は不要です。実験段階のレシーバーは接続のたびに「試し押し」で実機のリンクボタンを 1 回押してください。

<details>
<summary>操作の順序、音声入力のみ、調整</summary>

| 既定の順序 | 初期設定 | 操作 |
| --- | --- | --- |
| 1 拍目 | ⌃⌥D | 音声入力を開始。入力中は 1 回押して終了 |
| 2 拍目 | Return ↩ | アプリに応じて送信、改行、または確定 |
| 3 拍目 | ⌘Z | エディタで直前の操作を取り消す |

**fn ×2** などを登録するには、キーボードで同じ修飾キーを続けて 2 回押します。マイクのペアリングボタンの操作は従来どおりです。

初期設定は **音声入力 → 送信 → 取り消し** です。「ショートカット → アクションの順序」で自由に並べ替えられます。アップデート時は以前の順序を維持します。並べ替えても各操作のキーは変わりません。

**ショートカット → 音声入力のみ** は初期設定でオフです。オンにすると 1 回押して開始し、もう 1 回で終了します。メニュー、送信、取り消しは使わず、拍の調整も不要です。どちらのモードでも素早い 2 回押しは避けてください。

**Bluetooth でメニューを初めて使うときは調整が必要です。** アプリに戻ると「試し押し → 調整…」が自動で開きます。バックグラウンドではペアリングボタンを一度押して開きます。指示に従って 6 回選択します。毎回一度押して離し、目標の点灯時間の中ほどでもう一度押します。最後は一度だけ押し、バーが消えるのを待ちます。「この設定を使う」で保存するまで Bluetooth のショートカットは無効です。

[DJI の説明](https://repair.dji.com/help/content?customId=01700007737&spaceId=17&re=CN&lang=zh-CN&documentType=&paperDocType=ARTICLE) · [Bluetooth](Docs/Calibration.md)

</details>

<a id="codex"></a>
### Codex の設定

DJI Mic → **dji-vibe-mic** → 音声入力 → カーソル位置。音声認識とテキスト入力はクライアントが行います。「デバイス → Codex を設定 ↗」をクリックし、[ChatGPT](https://help.openai.com/ja-jp/articles/20001276-moving-to-the-new-chatgpt-desktop-app) デスクトップアプリの設定で「音声」を開きます。

1. **一般 → マイク** で **dji-vibe-mic (Virtual)** を選びます。ChatGPT の音声入力と音声チャットの両方に適用されます。macOS のデフォルト入力はそのままにします。
2. **音声入力 → すべてのアプリで音声入力** の下にある **ワンタップショートカット** を **⌃⌥D**（Control + Option + D）に設定します。1 回押すと開始し、もう 1 回押すと停止します。「ChatGPT での音声入力」と長押し用のショートカットはそのままで構いません。

dji-vibe-mic の「ショートカット → 音声入力」も同じキーにします。

設定画面を前面にして「音声入力をテスト」を試し、空の書類にカーソルを置いて操作を確認します。Return で送信するか改行するかはアプリによって異なります。

**プライバシー** · 仮想マイクの使用中のみ音声を処理します。本アプリは音声の保存やアップロード、テキストの読み取り、システムのデフォルト入力の変更を行いません。

## 対応機種とコミュニティ

[開発に参加](CONTRIBUTING.md) · [操作仕様 · macOS × DJI Mic Mini](Docs/Interaction.md)

**初代 Mic Mini** が基準機種です。**Mini 2** の Bluetooth 接続は実験段階です。**Mini 2S、Mic、Mic 2、Mic 3** は互換インターフェースで Mini のプロトコルを試せます。ボタンと音声の実機検証が必要です。

- [DJI マイクの対応機種を拡大](https://github.com/Misakago/dji-vibe-mic/issues/5) · 送信機を 1 台だけ接続して「試し押し」でお試しください。機種、ファームウェア、接続方法、ボタン・音声・再接続の結果を Issue や PR でお知らせください。録音や機器の識別情報は不要です。
- **Windows 11** · 本プロジェクトでは現在 macOS 版のみを配布しています。初代 Mic Mini の [USB レシーバー接続](https://github.com/Misakago/dji-vibe-mic/issues/6)と [Bluetooth 直接接続](https://github.com/Misakago/dji-vibe-mic/issues/7)の検証にご協力ください。Windows でのレシーバー接続については、[HYAIPE](https://github.com/HYAIPE/dji-viber-mic/tree/4e1697301d8779942a7da21e3fe2fc1d74ae74ac) と [AugmentedCamel](https://github.com/AugmentedCamel/dji-vibe-mic/tree/4530602bc5ab2fd95d5ce81c6d7599c9c981176a/Windows) のオープンソースのフォークをご覧ください。[@2217173240](https://github.com/2217173240) さんをはじめ、皆さんと一緒に Windows 版を開発できればうれしいです。

[Mac での検証結果](Docs/Verification.md) · [実機チェックリスト](Docs/Hardware.md)

<a id="update"></a>
## 更新と削除

毎日自動で確認します。「デバイス → ソフトウェアアップデート」で更新するか、次のコマンドを実行します。

```sh
brew upgrade --cask dji-vibe-mic
```

音声入力を終了し、クライアントで別の入力を選んでから削除してください。次のコマンドでアプリ、ログイン項目、仮想マイクを削除し、設定を残します。

```sh
brew uninstall --cask dji-vibe-mic
```

設定も削除する場合は `brew uninstall --cask --zap dji-vibe-mic` を使います。次回の再起動まで macOS のデバイス一覧に項目が残ることがあります。

<a id="repair"></a>
## 仮想マイクの修復

| 「デバイス」の表示 | 対処 |
| --- | --- |
| dji-vibe-mic | 読み込み済みです。クライアントで「dji-vibe-mic」を選んだか確認します。 |
| 使用中 · 無音 | 一時停止、送信機の接続、レシーバーのアクセス許可を確認します。 |
| 読み込み待ち、再読み込み待ち | 再インストールは不要です。再生、通話、録音を終了して「オーディオを再起動…」を選びます。承認するとすべてのアプリの音声が一時的に途切れます。後で Mac を再起動することもできます。 |
| 未インストール、破損、バージョン不一致 | 音声入力を終了し、`brew reinstall --cask misakago/tap/dji-vibe-mic` を実行して「再確認」をクリックします。 |
| 利用不可 | 「再確認」で再確認します。解決しない場合は[確認手順](Docs/Hardware.md)を参照してください。 |

<details>
<summary>診断とサウンド出力</summary>

「デバイス → 診断」でボタンの接続元と仮想マイクのレベルを確認します。キーボードで操作できても実機で反応しない場合は、試し押しを終了し、アクセシビリティの許可と調整状況を確認してください。

**デバイス → すべてのアプリで音声入力 → 音声入力をテスト** で実際のグローバル音声入力が始まります。設定を前面に保ち、マイクに軽く触れてください。Codex の音声入力バー、Core Audio による Codex の「dji-vibe-mic」使用状況、仮想入力への音声信号を順に確認します。音声は音声入力アプリが処理し、文字起こしの結果は検査しません。

録音中はキーを送りません。許可があれば ⌃⌥D など Control–Option と英字の組み合わせを自動送信します。それ以外は画面の案内に従ってください。設定画面を前面に保ちます。約 3 秒後、または「テストを終了」を押すと、同じ録音が続いていることを確認してからショートカットを一度だけ送り、バーが消えて Codex が入力を解放するまで待ちます。終了を確認できない場合は、音声入力が続いているときだけショートカットを押してください。

**サウンド出力の保護は初期設定でオンです。** DJI から短い通知音が鳴るだけでもボタン信号が途切れることがあります。接続時に macOS が出力を DJI に切り替えると、アプリは通常の出力とサウンドエフェクトの出力をそれぞれ元に戻そうとします。起動時にすでに DJI が選ばれていた場合やヘッドフォンが外れた場合は「デバイス → サウンド設定…」で出力先を選んでください。代わりにスピーカーを自動で選ぶことはありません。ほかの音声管理ツールを使う場合は「デバイス → 診断…」で「サウンド出力を保護」をオフにできます。

</details>

<details>
<summary>ソースからビルド</summary>

リポジトリのルートで `./Scripts/build.sh` を実行します。ビルドだけではシステムにインストールされません。両方のコンポーネントをインストールするには次を実行します。

```sh
./build/Delivery.noindex/Deploy install /Applications "$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
```

ソース版は `./build/Delivery.noindex/Deploy remove-source /Applications` で削除します。Homebrew 版は Homebrew で管理してください。別途コーデックや Blender を用意する必要はありません。[テストと配布](Docs/Distribution.md)も参照してください。

Mac 上の Git 作業ツリーで `./Scripts/verify.sh --full` を実行すると、アプリ、ドライバ、インストーラをローカルで検証できます。

</details>

## ライセンスとクレジット

**独立したオープンソースプロジェクトです。** DJI、OpenAI、Apple との提携関係はなく、各社の公認製品でもありません。

独自コードは [MIT](LICENSE) で公開しています。[Google liblc3](Vendor/liblc3/UPSTREAM.txt) と [Apache 2.0 ライセンス](Vendor/liblc3/LICENSE)を同梱しています。アイコンと 3D モデルの DJI 銘板は対応機器の識別用です。商標は各権利者に帰属し、本プロジェクトの MIT ライセンスの対象外です。

- プロトコルとレシーバーの参考資料は [MicFlow](https://github.com/Lucas-learner/MicFlow) · [dji-mic-mini](https://github.com/josh-vincent/dji-mic-mini) · [mickey](https://github.com/shaanguan/mickey) です。
- レシーバー調査に感謝 [taka-stack](https://github.com/Misakago/dji-vibe-mic/pull/1) · [JosssphZhou](https://github.com/JosssphZhou/dji-vibe-mic/tree/19999a68efb7a3e627e7ffb2cd94dfa71f75ffc3) · [Mic Control](https://miccontrol.app/blog/dji-receivers-same-usb-id/)
- DJI Mic Mini 2 · [John15263](https://github.com/John15263/dji-vibe-mic/commit/eefa84fb1ba849228d4b52cfe9f49ecfa65455fb) · [bruiselea](https://github.com/bruiselea/dji-vibe-mic-mini2/blob/a76c1f260e905130b96c496f134266059bac19c8/Docs/Mini2.ja.md)
- フル版 Xcode での Homebrew ビルド問題を特定した [qzz0518](https://github.com/Misakago/dji-vibe-mic/pull/4) さんにも感謝します。
