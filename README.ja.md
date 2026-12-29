# dji-vibe-mic

<img align="right" width="10%" src="Docs/Icon.png" alt="銀色の DJI 銘板と青いランプが付いた黒い送信機">

[English](README.md) · [简体中文](README.zh-Hans.md) · **日本語** · [한국어](README.ko.md)

**ボタンはひとつ。操作は3つ。どのアプリでも。**

初代 DJI Mic Mini のペアリングボタンで、Codex やほかの入力欄に少しずつ話して書き、取り消し、送信できます。集音はマイクに、文字起こしはデスクトップの音声入力機能に、編集は手元のアプリに。メニューバーのこのツールは、三者をつなぎます。

**独立したオープンソースプロジェクトです。** DJI、OpenAI、Apple との提携関係はなく、各社の公認製品でもありません。

https://github.com/user-attachments/assets/f7ed695b-992d-429c-9259-68c78e8ff6af

[インストール](#install) · [接続](#setup) · [Codex の設定](#codex) · [更新と削除](#update)

| ボタン | 初期設定 | 操作 |
| --- | --- | --- |
| 1 回 | ⌃⌥D | 音声入力を開始。もう一度押すと終了 |
| 2 回 | Return ↩ | アプリに応じて送信、改行、または確定 |
| 3 回 | ⌘Z | エディタで直前の操作を取り消す |

**初代送信機と USB レシーバーでの動作確認はこれからです。** まず「試し押し」で、次に空のローカル文書で間隔を確かめてください。3 回目の信号が丸ごと届かなかった場合、2 回押しとして認識されることがあります。

**DJI Mic Mini 2S は USB レシーバー経路のみ対応（experimental, untested on hardware）。** Bluetooth は初代のみ対応しています。

[Mac での検証結果](Docs/Verification.md) · [実機チェックリスト](Docs/Hardware.md)

<a id="install"></a>
## Homebrew でインストール

Apple シリコン搭載 Mac、macOS 26 以降、標準の場所にインストールした [Homebrew](https://brew.sh/) が必要です。

```sh
brew install --cask misakago/tap/dji-vibe-mic
```

**新しい Mac では Apple の [Command Line Tools](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools/) だけでビルドできます。** Xcode 本体は不要です。ツールがない場合は `xcode-select --install` を実行し、インストールが終わったら上のコマンドを実行してください。古い場合は「システム設定 → 一般 → ソフトウェアアップデート」で更新します。Swift 6.2 以降と macOS 26 以降の SDK が必要です。

[Tap](https://github.com/Misakago/homebrew-tap) がタグに対応するソースの SHA256 を検証し、一般ユーザー権限で次の 2 点をローカルビルドして署名します。

- `/Applications/dji-vibe-mic.app`
- `/Library/Audio/Plug-Ins/HAL/DictationInput.driver` — 「听写麦克风」という専用の仮想マイクを追加します。

Homebrew で初めてインストールすると、自動で「デバイス」が開きます。次回からは Finder または Spotlight で起動できます。

オーディオプラグインの書き込み時に macOS が管理者の承認を求めます。ローカルのアドホック署名を使用し、**Apple の公証は受けていません**。Gatekeeper は有効のまま、Homebrew は通常のユーザーで実行してください。インストーラはオーディオサービスを再起動しません。「読み込み待ち」と表示されたら、都合のよいときに Mac を再起動してください。

以前のローカル版から移行する場合も、音声入力を終えて同じコマンドを実行します。`~/Applications` 内の同名アプリも確認し、設定を引き継ぎます。手動で複製した場合は「アプリケーション」の 1 つだけを残してください。署名が変わると macOS が再度許可を求めることがあります。

<a id="setup"></a>
## 初期設定

表示言語は macOS の設定に従い、日本語、簡体字中国語、英語、韓国語に対応します。どの言語でも、入力デバイスの一覧には **「听写麦克风」** と表示されます。

1. 「デバイス」に「待ち受けを開始」が表示されたらクリックします。レシーバーはケースに入れたまま、送信機を 1 台だけ取り出します。ペアリングボタンを約 2 秒間押し、macOS の Bluetooth 設定で DJI Mic Mini に接続して、アプリの Bluetooth アクセスを許可します。
2. 「試し押し」で、ボタンから指の力を抜きながら約 0.3 秒間隔で押します。実機がなくても画面の 3D マイクをクリックできます。側面ボタンと下のカードに動作が反映されます。この画面ではショートカットを送信しません。
3. 「試し押し」を終了します。送信機または受信機が接続されると「デバイス」に「アクセシビリティ」が表示されます。実機のボタンでショートカットを送るときに許可してください。メニューを閉じ、「音声入力用マイク」が「待機中」になっていることを確認します。表示されない場合は[マイクの修復手順](#repair)をご覧ください。

<a id="codex"></a>
### Codex の設定

**「デバイス → Codex を設定 ↗」** をクリックすると、[Codex を含む新しい ChatGPT デスクトップアプリ](https://help.openai.com/ja-jp/articles/20001276-moving-to-the-new-chatgpt-desktop-app)の設定トップ画面が開き、移動できる小さなガイドが表示されます。サイドバーで **「音声」** を選び、次の 2 項目を設定してください。「スクリーンショット」から中国語の画面例をオフラインで確認できます。

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ja/Guide-dark.png"><img src="Docs/Screenshots/ja/Guide.png" width="380" alt="仮想マイクとシングルタップのショートカットを示す設定ガイド"></picture>
</p>

1. **一般 → マイク** で **听写麦克风 (Virtual)** を選びます。ChatGPT の音声入力と音声チャットの両方に適用されます。macOS のデフォルトの入出力は変更しません。
2. **音声入力 → すべてのアプリで音声入力** の下にある **ワンタップショートカット** を **⌃⌥D**（Control + Option + D）に設定します。1 回押すと開始し、もう 1 回押すと停止します。「ChatGPT での音声入力」と長押し用のショートカットはそのままで構いません。

dji-vibe-mic の「ショートカット → 1 回 · 音声入力」も同じキーにします。Esc でキーの登録をキャンセルできます。キーを変える場合は両方の設定をそろえ、同じキーを複数の音声入力アプリに登録しないでください。

<details>
<summary>2 か所の設定を画像で確認する（中国語表示）</summary>

<img src="Docs/Screenshots/Codex/Microphone.png" width="680" alt="マイクに「听写麦克风 (Virtual)」を選択した音声設定">

<img src="Docs/Screenshots/Codex/SingleTap.png" width="680" alt="「すべてのアプリで音声入力」のワンタップショートカットを ⌃⌥D に設定した画面">

</details>

### 音声入力を試す

テキストエディットで空の書類を開き、**⌃⌥D** を押して少し話し、もう一度 **⌃⌥D** を押します。文字が表示されたら、Codex の入力欄にカーソルを置いて、今度は送信機のペアリングボタンで試します。

1 回押して話し、もう 1 回押して停止します。文字が表示されてから次の段落を追加します。3 回押すと取り消し、内容を確認してから 2 回押すと送信できます。取り消す範囲はエディタによって異なります。dji-vibe-mic は本文を読まず、挿入の完了も判定しません。

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ja/Menu-dark.png"><img src="Docs/Screenshots/ja/Menu.png" width="236" alt="メニューバーのショートカットと操作ボタン"></picture>
</p>

<table><tr>
<td width="33%" valign="top"><picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ja/Device-dark.png"><img src="Docs/Screenshots/ja/Device.png" width="320" alt="デバイス、権限、音声入力用マイク、ソフトウェア更新"></picture></td>
<td width="33%" valign="top"><picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ja/Shortcuts-dark.png"><img src="Docs/Screenshots/ja/Shortcuts.png" width="320" alt="ショートカットと連続押しの間隔"></picture></td>
<td width="33%" valign="top"><picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ja/Practice-dark.png"><img src="Docs/Screenshots/ja/Practice.png" width="320" alt="3D 送信機を 3 回押すと「取り消し」が点灯"></picture></td>
</tr></table>

スクリーンショットは実際のアプリのもので、GitHub の外観に合わせて切り替わります。メニューは一時停止中、デバイス画面は未接続の状態、試し押しは画面上での操作です。動画の接続状態、送信機の動き、Codex の会話はデモ用です。

## オーディオとプライバシー

- Bluetooth を優先します。接続中はペアリングボタンを監視し、仮想マイクを読み取るアプリがある間だけ音声をデコードまたは転送します。最後のアプリが入力を解放すると処理を止めます。一時停止中は無音です。
- Bluetooth が切れた場合、許可済みの対応する DJI USB レシーバーがあれば切り替え、復帰後は Bluetooth に戻ります。両方使えない場合は無音です。送信機とレシーバーは事前にペアリングしてください。ソフトウェアでペアリングは変更できません。
- 直接接続には Bluetooth が必要です。試し押しと Codex の設定にはアクセシビリティは不要です。ガイドが ChatGPT の画面を読み取ったり操作したりすることはありません。実機のボタンからショートカットを送る際は、フォーカスの確認とキー送信にアクセシビリティを使います。このアプリが入力監視を使うのは USB ボタン、マイク権限を使うのは USB 音声の転送時だけです。音声入力クライアントの権限は別です。
- システムのデフォルト入力、出力、サウンドエフェクトの出力を変更しません。内蔵マイクにも切り替えません。仮想マイクは許可されたほかのアプリも利用できます。使用状況は全利用者の合計で、特定のアプリや音声入力の意図は判別できません。
- 音声の保存やアップロード、入力欄やクリップボードの読み取り、システム全体のキー入力の記録は行いません。文字起こしは選んだクライアントが担当します。通信は更新確認とインストール時に限ります。「ソフトウェアアップデート」を右クリックすると匿名の診断情報をコピーできます。自動送信はありません。

検出できたパケット欠落、フォーカスの移動、キーボードやマウスの操作、接続の切り替えがあると、判定中の操作を取り消します。USB HID では複数の送信機を区別できない場合があるため、レシーバー 1 台につき送信機 1 台を推奨します。[プロトコル](Docs/Protocol.md)と[インターフェイスの確認](Docs/Interface.md)も参照してください。

<a id="update"></a>
## 更新と削除

「デバイス → ソフトウェアアップデート」でバージョン番号をクリックするとリリースノートが開きます。正式版の自動確認は 1 日に最大 1 回です。失敗時は間隔を延ばします。手動確認はいつでも可能です。「更新」をクリックすると、使用が終わるのを待って Homebrew 経由で更新し、設定を引き継いで再起動します。正常で同じバージョンのドライバは維持し、変更が必要な場合は事前にお知らせします。ローカル版は [Homebrew に移行](#install)できます。

ターミナルからも更新できます。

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
| 待機中 | 読み込み済みです。クライアントで「听写麦克风」を選んだか確認します。 |
| 無音 | 一時停止、送信機の接続、USB の許可を確認します。 |
| 読み込み待ち、再読み込み待ち | インストール済みです。都合のよいときに Mac を再起動します。再インストールは不要です。 |
| 未インストール、破損、バージョン不一致 | 音声入力を終了し、`brew reinstall --cask misakago/tap/dji-vibe-mic` を実行して「再確認」をクリックします。 |
| 利用不可 | 「再確認」で再確認します。解決しない場合は[確認手順](Docs/Hardware.md)を参照してください。 |

## ソースからビルド

リポジトリのルートで `./Scripts/build.sh` を実行します。ビルドだけではシステムにインストールされません。両方のコンポーネントをインストールするには次を実行します。

```sh
./build/Delivery.noindex/Deploy install /Applications "$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
```

ソース版は `./build/Delivery.noindex/Deploy remove-source /Applications` で削除します。Homebrew 版は Homebrew で管理してください。別途コーデックや Blender を用意する必要はありません。[テストと配布](Docs/Distribution.md)も参照してください。

Mac 上の Git 作業ツリーで `./Scripts/verify.sh --full` を実行すると、アプリ、ドライバ、インストーラをローカルで検証できます。

## ライセンスとクレジット

独自コードは [MIT](LICENSE) で公開しています。[Google liblc3](Vendor/liblc3/UPSTREAM.txt) と [Apache 2.0 ライセンス](Vendor/liblc3/LICENSE)を同梱しています。アイコンと 3D モデルの DJI 銘板は対応機器の識別用です。商標は各権利者に帰属し、本プロジェクトの MIT ライセンスの対象外です。

- プロトコルとレシーバーの参考資料は [MicFlow](https://github.com/Lucas-learner/MicFlow) · [dji-mic-mini](https://github.com/josh-vincent/dji-mic-mini) · [mickey](https://github.com/shaanguan/mickey) です。
- 動画の親指には [WebXR Input Profiles](https://github.com/immersive-web/webxr-input-profiles/tree/f4992299601614adbfefd398dc8e281556bb7444/packages/assets/profiles/generic-hand)（[MIT © 2019 Amazon](https://github.com/immersive-web/webxr-input-profiles/blob/f4992299601614adbfefd398dc8e281556bb7444/packages/assets/LICENSE.md)）を使い、ポーズを調整してレンダリングしました。デモ画面は [codex-web](https://github.com/0xcaff/codex-web) を参考に描き直しました。
- 動画の星空は [GPT‑6 Astra](https://openai.com/index/gpt-6-astra/) を参考に、Vercel の [Spiral Galaxy](https://vgpu.sh/examples/spiral-galaxy)（[MIT © 2025 Vercel](https://github.com/vercel-labs/vgpu/blob/main/LICENSE)）を改変しました。星が集まり、送信機の立体的な輪郭を描きます。
