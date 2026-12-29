# dji-vibe-mic

<img align="right" width="10%" src="Docs/Icon.png" alt="은색 DJI 명판과 파란색 표시등이 달린 검은색 송신기">

[English](README.md) · [简体中文](README.zh-Hans.md) · [日本語](README.ja.md) · **한국어**

**버튼 하나. 세 가지 동작. 어떤 앱에서나.**

1세대 DJI Mic Mini의 페어링 버튼으로 Codex나 다른 앱의 입력란에 여러 번 나누어 말하고, 실행을 취소하고, 전송하세요. 마이크가 소리를 담고 데스크톱의 전역 받아쓰기 기능이 글로 옮깁니다. 편집은 현재 앱에 맡기고 이 메뉴 막대 도구는 그 사이를 연결합니다.

**독립 오픈 소스 프로젝트입니다.** DJI, OpenAI, Apple과 제휴 관계가 없으며 세 회사의 공식 제품이나 인증 제품이 아닙니다.

https://github.com/user-attachments/assets/f7ed695b-992d-429c-9259-68c78e8ff6af

[설치](#install) · [기기 연결](#setup) · [Codex 설정](#codex) · [업데이트 및 제거](#update)

| 버튼 | 단축키 | 동작 |
| --- | --- | --- |
| 한 번 | ⌃⌥D | 받아쓰기를 시작하고 한 번 더 눌러 종료 |
| 두 번 | Return ↩ | 현재 앱에 따라 전송, 줄바꿈 또는 확인 |
| 세 번 | ⌘Z | 편집기에서 마지막 동작 실행 취소 |

**1세대 송신기와 USB 수신기의 실기기 검증은 아직 끝나지 않았습니다.** 먼저 연습 화면에서 누르는 간격을 익힌 뒤 빈 로컬 문서에서 시험하세요. 세 번째 누름 신호가 통째로 누락되면 두 번 누른 것으로 인식할 수 있습니다.

**DJI Mic Mini 2S는 USB 수신기 경로만 지원합니다(experimental, untested on hardware).** Bluetooth는 1세대만 지원합니다.

[Mac 검증 결과](Docs/Verification.md) · [실기기 점검표](Docs/Hardware.md)

<a id="install"></a>
## Homebrew로 설치

Apple Silicon을 탑재한 Mac, macOS 26 이상, 표준 경로에 설치된 [Homebrew](https://brew.sh/)가 필요합니다.

```sh
brew install --cask misakago/tap/dji-vibe-mic
```

**새 Mac에서는 Apple [명령줄 도구](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools/)만으로 빌드할 수 있습니다.** Xcode 전체를 설치할 필요는 없습니다. 도구가 없다면 `xcode-select --install`을 실행하고 설치가 끝난 후 위 명령을 실행하세요. 버전이 오래된 경우 ‘시스템 설정 → 일반 → 소프트웨어 업데이트’에서 업데이트하세요. Swift 6.2 이상과 macOS 26 이상의 SDK가 필요합니다.

[Tap](https://github.com/Misakago/homebrew-tap)이 해당 태그의 소스 아카이브를 SHA256으로 확인한 다음 일반 사용자 권한으로 두 구성 요소를 로컬에서 빌드하고 서명합니다.

- `/Applications/dji-vibe-mic.app`
- `/Library/Audio/Plug-Ins/HAL/DictationInput.driver` — 전용 가상 입력 장치인 **听写麦克风**을 추가합니다.

Homebrew로 처음 설치하면 ‘기기’ 화면이 자동으로 열립니다. 이후에는 Finder나 Spotlight에서 앱을 다시 열 수 있습니다.

오디오 플러그인을 기록할 때 macOS에서 관리자 승인을 요청합니다. 로컬 임시 서명을 사용하며 **Apple 공증을 받지 않았습니다**. Gatekeeper는 켜 둔 채 일반 사용자로 Homebrew를 실행하세요. 설치 프로그램은 오디오 서비스를 재시작하지 않습니다. ‘로드 대기 중’이 표시되면 편할 때 Mac을 재시동하세요.

기존 로컬 설치본에서 이전할 때도 받아쓰기를 끝내고 같은 명령을 사용합니다. `~/Applications`에 있는 같은 이름의 앱을 확인해 이전하며 설정은 유지됩니다. 직접 복사한 앱이 있다면 응용 프로그램 폴더의 한 개만 남기세요. 서명이 바뀌면 macOS가 권한을 다시 요청할 수 있습니다.

<a id="setup"></a>
## 처음 설정하기

앱은 macOS 언어 설정에 따라 한국어, 중국어 간체, 영어, 일본어로 표시됩니다. 언어와 관계없이 오디오 입력 장치 목록에는 **听写麦克风**으로 표시됩니다.

1. ‘기기’에서 ‘버튼 감지 시작’이 보이면 클릭하세요. 수신기는 케이스 안에 두고 송신기 한 대만 꺼냅니다. 페어링 버튼을 약 2초간 누르고 macOS Bluetooth 설정에서 DJI Mic Mini를 연결한 다음 앱의 Bluetooth 접근을 허용하세요.
2. ‘연습’에서 버튼을 완전히 놓았다가 약 0.3초 간격으로 누릅니다. 기기가 없어도 화면의 3D 마이크를 클릭해 측면 버튼과 아래 카드의 반응을 확인할 수 있습니다. 연습 중에는 단축키를 보내지 않습니다.
3. ‘연습’을 종료하세요. 송신기나 수신기가 연결되면 ‘기기’에 ‘손쉬운 사용’이 표시됩니다. 실제 버튼으로 단축키를 보낼 때 권한을 허용하세요. 메뉴를 닫고 ‘받아쓰기 마이크’가 ‘대기 중’인지 확인하세요. 마이크가 보이지 않으면 [복구 방법](#repair)을 참고하세요.

<a id="codex"></a>
### Codex 설정

**기기 → Codex 설정 ↗**을 클릭하면 [Codex가 포함된 새 ChatGPT 데스크톱 앱](https://help.openai.com/ko-kr/articles/20001276-moving-to-the-new-chatgpt-desktop-app)의 설정 홈이 열리고 이동할 수 있는 작은 안내 창이 나타납니다. 사이드바에서 **음성 스타일**을 선택한 후 아래 두 항목을 설정하세요. ‘스크린샷 보기’를 누르면 오프라인에서도 중국어 화면 예시를 확인할 수 있습니다.

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ko/Guide-dark.png"><img src="Docs/Screenshots/ko/Guide.png" width="380" alt="가상 마이크와 한 번 누르기 단축키를 보여 주는 설정 안내"></picture>
</p>

1. ‘일반 → 마이크’에서 **听写麦克风 (Virtual)** 항목을 선택하세요. 이 설정은 ChatGPT의 받아쓰기와 음성 채팅에 모두 적용됩니다. macOS의 기본 입력과 출력은 그대로 두세요.
2. **받아쓰기 → 모든 앱에서 받아쓰기** 아래의 ‘한 번 누르기 단축키’에 **⌃⌥D**(Control + Option + D)를 지정하세요. 한 번 누르면 시작하고 다시 누르면 멈춥니다. ‘ChatGPT에서 받아쓰기’와 길게 누르는 단축키는 그대로 두세요.

dji-vibe-mic의 ‘단축키 → 한 번 · 받아쓰기’에도 같은 키를 지정하세요. Esc를 누르면 단축키 입력이 취소됩니다. 다른 키를 쓰려면 양쪽을 함께 바꾸고, 여러 받아쓰기 앱에 같은 키를 중복 등록하지 마세요.

<details>
<summary>두 설정의 스크린샷 보기(중국어 화면)</summary>

<img src="Docs/Screenshots/Codex/Microphone.png" width="680" alt="음성 설정에서 마이크를 听写麦克风 (Virtual)로 선택한 화면">

<img src="Docs/Screenshots/Codex/SingleTap.png" width="680" alt="‘모든 앱에서 받아쓰기’ 아래의 ‘한 번 누르기 단축키’를 ⌃⌥D로 설정한 화면">

</details>

### 받아쓰기 확인

텍스트 편집기에서 빈 문서를 열고 ⌃⌥D를 누른 뒤 짧게 말하고 ⌃⌥D를 다시 누르세요. 글자가 나타나면 Codex 입력란에 커서를 놓고 송신기의 페어링 버튼으로 같은 동작을 해 보세요.

한 번 누르고 말한 뒤 다시 한 번 눌러 멈춥니다. 글자가 나타나면 다음 문단을 이어서 말하세요. 세 번 누르면 실행이 취소되고, 내용을 확인한 뒤 두 번 누르면 전송됩니다. 실행 취소 범위는 편집기가 결정합니다. dji-vibe-mic은 텍스트를 읽지 않으며 입력이 끝났는지도 판단할 수 없습니다.

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ko/Menu-dark.png"><img src="Docs/Screenshots/ko/Menu.png" width="236" alt="메뉴 막대의 단축키와 하단 제어 버튼"></picture>
</p>

<table><tr>
<td width="33%" valign="top"><picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ko/Device-dark.png"><img src="Docs/Screenshots/ko/Device.png" width="320" alt="기기, 권한, 받아쓰기 마이크, 소프트웨어 업데이트"></picture></td>
<td width="33%" valign="top"><picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ko/Shortcuts-dark.png"><img src="Docs/Screenshots/ko/Shortcuts.png" width="320" alt="세 가지 단축키와 연속 누르기 간격"></picture></td>
<td width="33%" valign="top"><picture><source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/ko/Practice-dark.png"><img src="Docs/Screenshots/ko/Practice.png" width="320" alt="3D 송신기를 세 번 누르면 실행 취소 카드가 강조됩니다"></picture></td>
</tr></table>

실제 앱 화면은 GitHub의 밝은 모드와 어두운 모드에 맞춰 바뀝니다. 메뉴는 일시 정지 상태, 기기 화면은 연결 전 상태이며 연습 결과는 화면을 클릭해 얻었습니다. 영상의 연결 상태와 송신기 동작, Codex 대화는 사용 예시입니다.

## 오디오 및 개인정보 보호

- Bluetooth를 우선합니다. 버튼 감시를 켜면 페어링 버튼을 확인하며 가상 마이크를 읽는 클라이언트가 있을 때만 오디오를 디코딩하거나 전달합니다. 마지막 클라이언트가 입력을 해제하면 처리를 멈춥니다. 일시 정지 중에는 무음입니다.
- Bluetooth 연결이 끊기면 권한이 있는 호환 DJI USB 수신기로 전환할 수 있습니다. 연결이 복구되면 Bluetooth로 돌아갑니다. 둘 다 없으면 무음입니다. 송신기와 수신기는 미리 페어링해야 합니다. 앱은 하드웨어의 페어링을 바꿀 수 없습니다.
- 직접 연결에는 Bluetooth 권한이 필요합니다. 연습과 Codex 설정에는 손쉬운 사용 권한이 필요하지 않습니다. 안내 창은 ChatGPT 화면을 읽거나 조작하지 않습니다. 실제 버튼으로 단축키를 보낼 때만 손쉬운 사용으로 입력 포커스를 확인하고 키를 전송합니다. 이 앱에서 입력 모니터링은 USB 버튼에만, 마이크 권한은 USB 오디오 전달에만 사용합니다. 받아쓰기 앱의 권한은 별도입니다.
- 시스템 기본 입력, 출력, 사운드 효과 장치를 바꾸지 않으며 내장 마이크로 전환하지 않습니다. 접근이 허용된 다른 앱도 가상 마이크를 읽을 수 있습니다. 사용 상태는 전체 클라이언트를 합산하므로 어느 앱이 받아쓰기 중인지 알 수 없습니다.
- 오디오를 저장하거나 업로드하지 않습니다. 입력란과 클립보드를 읽거나 시스템 키 입력을 기록하지 않습니다. 음성 인식은 선택한 클라이언트가 처리합니다. 네트워크는 업데이트 확인과 설치에만 사용합니다. ‘소프트웨어 업데이트’를 보조 클릭하면 익명 진단 요약을 복사할 수 있습니다. 자동으로 전송되는 정보는 없습니다.

패킷 손실, 포커스 변경, 다른 키보드나 마우스 조작, 기기 전환이 감지되면 판정 중인 동작을 취소합니다. USB HID 보고서로 여러 송신기를 구분하지 못할 수 있으므로 수신기 한 대에 송신기 한 대를 권장합니다. [프로토콜](Docs/Protocol.md)과 [인터페이스 검토](Docs/Interface.md)를 참고하세요.

<a id="update"></a>
## 업데이트 및 제거

‘기기 → 소프트웨어 업데이트’에서 버전 번호를 누르면 릴리스 노트가 열립니다. 정식 버전은 하루에 최대 한 번 자동으로 확인하고 실패하면 확인 간격을 늘립니다. 수동 확인은 언제든지 할 수 있습니다. ‘업데이트’를 누르면 사용이 끝나기를 기다렸다가 Homebrew로 업데이트한 후 기존 설정으로 다시 열립니다. 정상인 동일 버전 드라이버는 유지하며 변경이 필요한 경우 미리 안내합니다. 로컬 설치본은 [Homebrew로 이전](#install)할 수 있습니다.

터미널에서도 업데이트할 수 있습니다.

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
| 대기 중 | 로드되었습니다. 클라이언트에서 ‘听写麦克风’을 선택했는지 확인하세요. |
| 무음 | 일시 정지 상태, 송신기 연결 및 USB 권한을 확인하세요. |
| 로드 대기 중 또는 다시 로드 대기 중 | 설치된 상태입니다. 편할 때 Mac을 재시동하세요. 재설치는 필요하지 않습니다. |
| 구성 요소 없음, 구성 요소 손상 또는 버전 불일치 | 받아쓰기를 종료하고 `brew reinstall --cask misakago/tap/dji-vibe-mic`을 실행한 뒤 ‘다시 확인’을 누르세요. |
| 사용할 수 없음 | ‘다시 확인’으로 다시 확인하세요. 해결되지 않으면 [문제 해결 절차](Docs/Hardware.md)를 참고하세요. |

## 소스에서 빌드

저장소 루트에서 `./Scripts/build.sh`를 실행합니다. 빌드만으로는 시스템에 설치되지 않습니다. 두 구성 요소를 설치하려면 다음 명령을 실행하세요.

```sh
./build/Delivery.noindex/Deploy install /Applications "$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
```

소스 설치본은 `./build/Delivery.noindex/Deploy remove-source /Applications`로 제거합니다. Homebrew 설치본은 Homebrew로 관리하세요. 별도 코덱이나 Blender를 설치할 필요가 없습니다. [테스트 및 배포](Docs/Distribution.md)를 참고하세요.

Mac에 복제한 Git 저장소에서 `./Scripts/verify.sh --full`을 실행하면 앱, 드라이버, 설치 과정을 로컬에서 테스트할 수 있습니다.

## 라이선스 및 참고 자료

직접 작성한 코드는 [MIT](LICENSE)로 배포합니다. [Google liblc3](Vendor/liblc3/UPSTREAM.txt)와 [Apache 2.0 라이선스](Vendor/liblc3/LICENSE)를 포함합니다. 아이콘과 3D 모델의 DJI 명판은 지원 기기를 식별하기 위한 것입니다. 상표는 각 권리자에게 귀속되며 프로젝트의 MIT 라이선스에 포함되지 않습니다.

- 프로토콜과 수신기는 [MicFlow](https://github.com/Lucas-learner/MicFlow) · [dji-mic-mini](https://github.com/josh-vincent/dji-mic-mini) · [mickey](https://github.com/shaanguan/mickey)를 참고했습니다.
- 영상의 엄지손가락은 [WebXR Input Profiles](https://github.com/immersive-web/webxr-input-profiles/tree/f4992299601614adbfefd398dc8e281556bb7444/packages/assets/profiles/generic-hand)([MIT © 2019 Amazon](https://github.com/immersive-web/webxr-input-profiles/blob/f4992299601614adbfefd398dc8e281556bb7444/packages/assets/LICENSE.md))의 모델을 가져와 자세를 조정하고 렌더링했습니다. 데모 창은 [codex-web](https://github.com/0xcaff/codex-web)를 참고해 다시 그렸습니다.
- 영상의 밤하늘은 [GPT‑6 Astra](https://openai.com/index/gpt-6-astra/)를 참고해 Vercel의 [Spiral Galaxy](https://vgpu.sh/examples/spiral-galaxy)([MIT © 2025 Vercel](https://github.com/vercel-labs/vgpu/blob/main/LICENSE))를 수정했습니다. 별들이 모여 송신기의 입체적인 윤곽을 만듭니다.
