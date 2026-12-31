# dji-vibe-mic<img align="right" width="40" src="Docs/Icon.png" alt="은색 DJI 명판과 파란색 표시등이 달린 검은색 송신기">

<sub>[English](README.md) · [简体中文](README.zh-Hans.md) · [繁體中文](README.zh-Hant.md) · [日本語](README.ja.md) · **한국어**</sub>

**버튼 하나. 세 가지 동작. 어떤 앱에서나.** DJI Mic 페어링 버튼으로 받아쓰기, 전송, 실행 취소를 제어하세요.

<a id="install"></a>

```sh
brew install --cask misakago/tap/dji-vibe-mic
```

<details>
<summary>Apple silicon · macOS 26+ · 설치 안내</summary>

[Homebrew](https://brew.sh/) · 최신 Apple 명령줄 도구(`xcode-select --install`).

Homebrew가 로컬에서 빌드하고 서명합니다. 가상 마이크 설치를 승인하면 처음 설치할 때 앱이 자동으로 열립니다. Apple 공증은 받지 않았습니다.

</details>

[기기 연결](#setup) · [Codex 설정](#codex) · [업데이트 및 제거](#update)

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ko/Menu-dark.png"><img src="Docs/Screenshots/ko/Menu.png" width="34.28%" alt="메뉴 막대의 단축키와 하단 제어 버튼"></picture>&nbsp;&nbsp;&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ko/Selector-dark.gif"><img src="Docs/Screenshots/ko/Selector.gif" width="58.72%" alt="첫 박자에 받아쓰기를 선택하고 한 번 눌러 종료합니다. 메뉴를 다시 열고 두 번째 박자에 전송을 선택합니다."></picture>
</p>

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ko/Device-dark.png"><img src="Docs/Screenshots/ko/Device.png" width="31%" alt="기기, 권한, 가상 마이크, 소프트웨어 업데이트"></picture>&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ko/Shortcuts-dark.png"><img src="Docs/Screenshots/ko/Shortcuts.png" width="31%" alt="단축키, 강조 색상 및 박자 길이"></picture>&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ko/Practice-dark.png"><img src="Docs/Screenshots/ko/Practice.png" width="31%" alt="3D 송신기로 연습"></picture>
</p>

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/en/Models-dark.png"><img src="Docs/Screenshots/en/Models.png" width="95%" alt="DJI Mic Mini · Mini 2 · Mini 2S · Mic · Mic 2 · Mic 3"></picture>
</p>

<p align="center"><sub>화면에는 예시 데이터가 표시됩니다. 연습에서 볼 수 있는 6개 모델의 지원 범위는 아래에서 확인하세요.</sub></p>

<details>
<summary>보정 및 Codex 설정 화면</summary>

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ko/Calibration-dark.png"><img src="Docs/Screenshots/ko/Calibration.png" width="44.62%" alt="Bluetooth 보정 화면 보기(모의 버튼 입력)"></picture>&nbsp;&nbsp;&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ko/Guide-dark.png"><img src="Docs/Screenshots/ko/Guide.png" width="48.38%" alt="가상 마이크와 한 번 누르기 단축키를 보여 주는 설정 안내"></picture>
</p>

</details>

**받아쓰기 ⌃⌥D · 전송 ↩ · 실행 취소 ⌘Z**

한 번 눌러 메뉴를 열고 원하는 동작이 켜지면 다시 누르세요. 기다리면 취소됩니다. **Codex 받아쓰기 중에는 한 번 누르면 종료됩니다.** 1세대 Mic Mini는 빠르게 두 번 누르면 수신기 모드로 전환될 수 있습니다.

<a id="setup"></a>
## 처음 설정하기

‘기기’에서 단축키 전송을 위해 ‘손쉬운 사용’을 허용하세요. ‘연습’에서는 단축키를 보내지 않고 버튼을 시험할 수 있습니다.

- **1세대 Mic Mini Bluetooth 연결** · 페어링 버튼을 2초간 누르고 macOS Bluetooth 설정에서 연결한 뒤 앱의 Bluetooth 접근을 허용하세요. ‘연습 → 보정’에서 여섯 번 선택하고 저장하면 버튼을 누른 뒤 Mac이 신호를 받기까지의 지연을 보정합니다.
- **수신기** · 송신기와 페어링한 **수신기**를 USB로 Mac에 연결하세요. 버튼에는 입력 모니터링, 오디오에는 마이크 권한이 필요합니다. ‘수신기만’ 사용하면 보정을 건너뜁니다. 실험 단계인 수신기는 연결할 때마다 ‘연습’에서 실제 페어링 버튼을 한 번 누르세요.

<details>
<summary>동작 순서, 받아쓰기 전용 모드 및 보정</summary>

| 기본 순서 | 단축키 | 동작 |
| --- | --- | --- |
| 첫 박자 | ⌃⌥D | 받아쓰기 시작. 받아쓰기 중에는 한 번 눌러 종료 |
| 둘째 박자 | Return ↩ | 현재 앱에 따라 전송, 줄바꿈 또는 확인 |
| 셋째 박자 | ⌘Z | 편집기에서 마지막 동작 실행 취소 |

**fn ×2** 같은 단축키를 등록하려면 키보드에서 같은 보조 키를 두 번 누르세요. 마이크 페어링 버튼 사용법은 그대로입니다.

기본 순서는 **받아쓰기 → 전송 → 실행 취소**입니다. ‘단축키 → 동작 순서’에서 원하는 순서로 바꿀 수 있습니다. 업데이트하면 기존 순서가 유지됩니다. 순서를 바꿔도 각 동작의 단축키는 그대로입니다.

**단축키 → 받아쓰기만 사용**은 기본적으로 꺼져 있습니다. 켜면 한 번 눌러 시작하고 다시 눌러 종료합니다. 메뉴와 전송, 실행 취소는 숨겨지고 박자 보정은 필요 없습니다. 어느 모드에서도 빠르게 두 번 누르지 마세요.

**Bluetooth 메뉴를 처음 사용할 때는 반드시 보정하세요.** 앱으로 돌아오면 ‘연습 → 보정…’이 자동으로 열립니다. 앱이 백그라운드에 있으면 페어링 버튼을 한 번 눌러 안내를 여세요. 안내에 따라 여섯 번 선택하세요. 매번 버튼을 눌렀다 완전히 놓고 목표 아이콘이 켜진 시간의 중간쯤에 다시 누르세요. 마지막에는 한 번만 누르고 막대가 사라질 때까지 기다리세요. ‘이 타이밍 사용’을 눌러 저장하기 전에는 Bluetooth 단축키가 비활성화됩니다.

[DJI 안내](https://repair.dji.com/help/content?customId=01700007737&spaceId=17&re=CN&lang=zh-CN&documentType=&paperDocType=ARTICLE) · [Bluetooth](Docs/Calibration.md)

</details>

<a id="codex"></a>
### Codex 설정

DJI Mic → **dji-vibe-mic** → 전역 받아쓰기 → 커서 위치. 음성 인식과 텍스트 입력은 받아쓰기 앱이 담당합니다. ‘기기 → Codex 설정 ↗’을 클릭하고 [ChatGPT](https://help.openai.com/ko-kr/articles/20001276-moving-to-the-new-chatgpt-desktop-app) 데스크톱 앱 설정에서 ‘음성 스타일’을 선택하세요.

1. ‘일반 → 마이크’에서 **dji-vibe-mic (Virtual)** 항목을 선택하세요. 이 설정은 ChatGPT의 받아쓰기와 음성 채팅에 모두 적용됩니다. macOS의 기본 입력은 그대로 두세요.
2. **받아쓰기 → 모든 앱에서 받아쓰기** 아래의 ‘한 번 누르기 단축키’에 **⌃⌥D**(Control + Option + D)를 지정하세요. 한 번 누르면 시작하고 다시 누르면 멈춥니다. ‘ChatGPT에서 받아쓰기’와 길게 누르는 단축키는 그대로 두세요.

dji-vibe-mic의 ‘단축키 → 받아쓰기’에도 같은 키를 지정하세요. Esc를 누르면 단축키 입력이 취소됩니다. 다른 키를 쓰려면 양쪽을 함께 바꾸고, 여러 받아쓰기 앱에 같은 키를 중복 등록하지 마세요.

설정 창을 앞에 두고 ‘받아쓰기 테스트’를 누르세요. 빈 문서에 커서를 놓고 동작을 확인하세요. Return 키가 전송과 줄바꿈 중 어떤 동작을 할지는 현재 앱에 따라 다릅니다.

**개인정보 보호** · 앱이 가상 마이크를 읽는 동안에만 오디오를 처리합니다. 이 앱은 오디오를 저장하거나 업로드하지 않으며 텍스트를 읽거나 기본 입력을 변경하지 않습니다.

## 지원 모델과 커뮤니티

[기여 안내](CONTRIBUTING.md) · [상호작용 기준 · macOS × DJI Mic Mini](Docs/Interaction.md)

**1세대 Mic Mini**가 기준 모델입니다. **Mini 2**의 Bluetooth 연결은 실험 단계입니다. **Mini 2S, Mic, Mic 2, Mic 3**는 호환 인터페이스에서 Mini 프로토콜을 시험할 수 있습니다. 버튼과 오디오는 실기 검증이 필요합니다.

- [DJI 마이크 지원 확대](https://github.com/Misakago/dji-vibe-mic/issues/5) · 송신기 한 대만 연결하고 ‘연습’에서 테스트하세요. 모델, 펌웨어, 연결 방식, 버튼과 오디오 및 재연결 결과를 이슈나 PR로 알려 주세요. 녹음 파일이나 기기 식별 정보는 올리지 마세요.
- **Windows 11** · 현재 이 프로젝트는 macOS 버전만 배포합니다. 1세대 Mic Mini의 [USB 수신기 연결](https://github.com/Misakago/dji-vibe-mic/issues/6) 또는 [Bluetooth 직접 연결](https://github.com/Misakago/dji-vibe-mic/issues/7)을 테스트해 주세요. Windows 수신기 지원은 [HYAIPE](https://github.com/HYAIPE/dji-viber-mic/tree/4e1697301d8779942a7da21e3fe2fc1d74ae74ac)와 [AugmentedCamel](https://github.com/AugmentedCamel/dji-vibe-mic/tree/4530602bc5ab2fd95d5ce81c6d7599c9c981176a/Windows)의 오픈 소스 포크에서 살펴볼 수 있습니다. [@2217173240](https://github.com/2217173240) 님과 커뮤니티 여러분을 Windows 버전 개발에 초대합니다.

[Mac 검증 결과](Docs/Verification.md) · [실기기 점검표](Docs/Hardware.md)

<a id="update"></a>
## 업데이트 및 제거

매일 자동으로 확인합니다. ‘기기 → 소프트웨어 업데이트’에서 업데이트하거나 다음 명령을 실행하세요.

```sh
brew upgrade --cask dji-vibe-mic
```

받아쓰기를 종료하고 클라이언트에서 다른 입력을 선택하세요. 다음 명령은 앱, 로그인 항목, 가상 마이크를 제거하고 개인 설정을 남깁니다.

```sh
brew uninstall --cask dji-vibe-mic
```

설정까지 지우려면 `brew uninstall --cask --zap dji-vibe-mic`을 사용합니다. 다음 재시동까지 macOS 장치 목록에 기존 항목이 남아 있을 수 있습니다.

<a id="repair"></a>
## 가상 마이크 복구

| ‘기기’ 상태 | 조치 |
| --- | --- |
| dji-vibe-mic | 로드되었습니다. 클라이언트에서 ‘dji-vibe-mic’을 선택했는지 확인하세요. |
| 사용 중 · 무음 | 일시 정지 상태, 송신기 연결 및 수신기 권한을 확인하세요. |
| 로드 대기 중 또는 다시 로드 대기 중 | 재설치할 필요가 없습니다. 재생, 통화, 녹음을 끝낸 후 ‘오디오 재시작…’을 선택하세요. 승인하면 모든 앱의 오디오가 잠시 중단됩니다. 나중에 Mac을 재시동해도 됩니다. |
| 구성 요소 없음, 구성 요소 손상 또는 버전 불일치 | 받아쓰기를 종료하고 `brew reinstall --cask misakago/tap/dji-vibe-mic`을 실행한 뒤 ‘다시 확인’을 누르세요. |
| 사용할 수 없음 | ‘다시 확인’으로 다시 확인하세요. 해결되지 않으면 [문제 해결 절차](Docs/Hardware.md)를 참고하세요. |

<details>
<summary>진단 및 사운드 출력</summary>

‘기기 → 진단’에서 버튼 입력 경로와 가상 마이크 신호를 확인하세요. 키보드 단축키만 작동한다면 연습을 종료하고 손쉬운 사용 권한과 보정 상태를 확인하세요.

**기기 → 모든 앱에서 받아쓰기 → 받아쓰기 테스트**를 선택하면 실제 전역 받아쓰기가 시작됩니다. 설정 창을 활성 상태로 두고 마이크를 살짝 두드리세요. Codex 받아쓰기 막대, Core Audio에서 확인한 Codex의 ‘dji-vibe-mic’ 사용 여부, 가상 입력으로 전달된 오디오 신호를 차례로 확인합니다. 음성은 받아쓰기 앱에서 처리하며 변환된 텍스트는 검사하지 않습니다.

이미 녹음 중이면 키를 보내지 않습니다. 권한이 있으면 ⌃⌥D 등 Control–Option과 영문자 조합을 자동으로 보냅니다. 그 외에는 화면 안내를 따르세요. 설정 창을 앞에 두세요. 약 3초 후 또는 ‘테스트 종료’를 누르면 같은 녹음이 진행 중인지 확인한 뒤 단축키를 한 번만 보내고 막대가 사라지고 Codex가 입력을 해제할 때까지 기다립니다. 종료가 확인되지 않으면 받아쓰기가 계속되는 경우에만 단축키를 누르세요.

**사운드 출력 보호는 기본으로 켜져 있습니다.** 짧은 알림음도 DJI로 재생되면 버튼 신호가 끊길 수 있습니다. 연결 시 macOS가 출력을 DJI로 바꾸면 앱이 일반 사운드와 효과음의 이전 출력 장치를 각각 복원합니다. 앱을 열 때 이미 DJI가 선택되어 있거나 헤드폰 연결이 끊겼다면 ‘기기 → 사운드 설정…’에서 안전한 출력 장치를 선택하세요. 앱이 임의로 스피커를 대신 선택하지 않습니다. 다른 오디오 관리 도구를 사용한다면 ‘기기 → 진단…’에서 ‘사운드 출력 보호’를 끌 수 있습니다.

</details>

<details>
<summary>소스에서 빌드</summary>

저장소 루트에서 `./Scripts/build.sh`를 실행합니다. 빌드만으로는 시스템에 설치되지 않습니다. 두 구성 요소를 설치하려면 다음 명령을 실행하세요.

```sh
./build/Delivery.noindex/Deploy install /Applications "$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
```

소스 설치본은 `./build/Delivery.noindex/Deploy remove-source /Applications`로 제거합니다. Homebrew 설치본은 Homebrew로 관리하세요. 별도 코덱이나 Blender를 설치할 필요가 없습니다. [테스트 및 배포](Docs/Distribution.md)를 참고하세요.

Mac에 복제한 Git 저장소에서 `./Scripts/verify.sh --full`을 실행하면 앱, 드라이버, 설치 과정을 로컬에서 테스트할 수 있습니다.

</details>

## 라이선스 및 참고 자료

**독립 오픈 소스 프로젝트입니다.** DJI, OpenAI, Apple과 제휴 관계가 없으며 세 회사의 공식 제품이나 인증 제품이 아닙니다.

직접 작성한 코드는 [MIT](LICENSE)로 배포합니다. [Google liblc3](Vendor/liblc3/UPSTREAM.txt)와 [Apache 2.0 라이선스](Vendor/liblc3/LICENSE)를 포함합니다. 아이콘과 3D 모델의 DJI 명판은 지원 기기를 식별하기 위한 것입니다. 상표는 각 권리자에게 귀속되며 프로젝트의 MIT 라이선스에 포함되지 않습니다.

- 프로토콜과 수신기는 [MicFlow](https://github.com/Lucas-learner/MicFlow) · [dji-mic-mini](https://github.com/josh-vincent/dji-mic-mini) · [mickey](https://github.com/shaanguan/mickey)를 참고했습니다.
- 수신기 연구에 도움을 주신 분들 [taka-stack](https://github.com/Misakago/dji-vibe-mic/pull/1) · [JosssphZhou](https://github.com/JosssphZhou/dji-vibe-mic/tree/19999a68efb7a3e627e7ffb2cd94dfa71f75ffc3) · [Mic Control](https://miccontrol.app/blog/dji-receivers-same-usb-id/)
- DJI Mic Mini 2 · [John15263](https://github.com/John15263/dji-vibe-mic/commit/eefa84fb1ba849228d4b52cfe9f49ecfa65455fb) · [bruiselea](https://github.com/bruiselea/dji-vibe-mic-mini2/blob/a76c1f260e905130b96c496f134266059bac19c8/Docs/Mini2.ja.md)
- 전체 Xcode를 사용할 때 발생하는 Homebrew 빌드 문제를 찾아주신 [qzz0518](https://github.com/Misakago/dji-vibe-mic/pull/4) 님께도 감사드립니다.
