# 한지 (Hanji)

**맥에서 HWP·HWPX 문서를 무료로 열고 고치는 편집기**

[![CI](https://github.com/daeha76/hanji/actions/workflows/ci.yml/badge.svg)](https://github.com/daeha76/hanji/actions/workflows/ci.yml)
![status: beta](https://img.shields.io/badge/status-beta-orange)
![platform: macOS 14+](https://img.shields.io/badge/platform-macOS%2014%2B-lightgrey)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

[English](README.en.md)

> **⚠️ 베타 테스트 단계예요.** 기능이 자주 바뀌고 버그가 있을 수 있어요. 중요한 문서는 꼭 사본으로
> 작업해 주세요. 문제를 발견하면 [이슈](https://github.com/daeha76/hanji/issues)로 알려 주시면 큰 도움이 돼요.

Windows 한글이나 유료 서비스 없이, 맥에서 바로 HWP 문서를 열고 편집하고 저장해요.
한글(Windows)을 쓰던 분이 손에 익은 **한컴 단축키를 그대로** 쓸 수 있게 만드는 데 집중하고 있어요.

<!-- 스크린샷/시연 GIF 자리: docs/images/screenshot.png 를 추가한 뒤 아래 주석을 푸세요 -->
<!-- ![한지 화면](docs/images/screenshot.png) -->

## 특징

- **HWP·HWPX 열기·편집·저장**: 열린 형식 그대로 저장해요. 저장하기 전에 엔진으로 다시 열어 검증하고, 처음 저장할 때 원본 사본(`.orig`)을 남겨요. 사본은 앱 전용 폴더에 모이고, 파일 메뉴 → "원본 백업 폴더 열기"로 볼 수 있어요.
- **한컴 단축키**: 한글(Windows)의 단축키와 편집 동작을 맞춰 가고 있어요. 현황은 [docs/hancom-shortcuts.md](docs/hancom-shortcuts.md)에 있어요.
- **오프라인**: 문서가 외부로 전송되지 않아요. 편집 화면도 앱 안에서만 돌아요.
- **Finder 미리보기**: 스페이스바(Quick Look)로 내용을 바로 볼 수 있고, 아이콘에 첫 쪽 썸네일이 보여요.

## 설치

[Releases](https://github.com/daeha76/hanji/releases/latest)에서 서명·공증된 `Hanji-<버전>.dmg`를 받아 열고, 한지를 응용 프로그램 폴더로 끌어다 놓으면 돼요(macOS 14 이상).
Mac App Store 배포는 심사 중이고, Homebrew 설치는 준비 중이에요. [소스에서 빌드](#소스에서-빌드)해서 실행할 수도 있어요.

## 어떻게 만들어졌나요

한지는 오픈소스 HWP 엔진 **[rhwp](https://github.com/edwardkim/rhwp)**(MIT, Edward Kim)를 **활용**해서 만든 독립 프로젝트예요.

- rhwp 저장소를 포크하거나 고쳐 올리지 않아요. 정해진 버전(v0.9.2)을 받아 와서, 맥 앱에 필요한 부분만 패치(`web/patches/`)로 얹어 빌드해요.
- 문서 읽기·쓰기·조판은 rhwp가, 맥 앱 껍데기·저장 검증·한컴 단축키·Quick Look은 한지가 맡아요.
- 엔진 자체의 버그는 가능하면 rhwp에도 알리고 있어요. 좋은 엔진을 공개해 주신 rhwp 기여자분들께 감사드려요.

자세한 고지는 [NOTICE.md](NOTICE.md)에 있어요.

```
core/   Rust: rhwp를 감싼 C ABI 정적 라이브러리 (열기·렌더·저장 검증)
web/    rhwp-studio 에디터 화면을 오프라인 묶음으로 빌드 + 한지 패치
app/    Swift/AppKit 맥 앱 (WKWebView + 에디터), Quick Look 확장
docs/   인계 문서, 한컴 단축키 현황
```

설계와 결정 사항은 [plan.md](plan.md), 진행 상황은 [docs/HANDOFF.md](docs/HANDOFF.md)에 있어요.

## 로드맵

| 단계 | 내용 | 상태 |
|---|---|---|
| 1 | 맥에서 HWP·HWPX 안정적으로 열고 편집·저장 (멈춤 없애기, 한컴 단축키) | 진행 중 (베타) |
| 2 | 서명·공증된 dmg(완료), Mac App Store(심사 중), Homebrew 설치, 자동 업데이트 | 진행 중 |
| 3 | **문서 생성 API**: 다른 프로그램이 API로 HWP 문서를 쉽게 만들 수 있게 (라이브러리·명령줄 도구 등) | 계획 |
| 4 | Windows 판 | 계획 |
| 장기 | 표 계산·프레젠테이션 문서까지 다루는 오피스 도구 | 아이디어 단계 |

의견이나 원하는 기능은 [이슈](https://github.com/daeha76/hanji/issues)나 Discussions에 남겨 주세요.

## 소스에서 빌드

필요한 것: macOS 14 이상(Apple Silicon), Xcode, Rust(`rustup`), Node.js, [XcodeGen](https://github.com/yonaskolb/XcodeGen)

```bash
web/build.sh                     # 에디터 화면 묶음 빌드 (rhwp v0.9.2를 받아 패치 적용)
cd app && xcodegen && xcodebuild -project OpenHWP.xcodeproj -scheme OpenHWP -configuration Release build
```

## 테스트

```bash
cd core && cargo test
cd core && cargo build --release && cd ../app/HwpKit && swift test
```

## 함께 만들어요

버그 제보, 한컴과 다르게 동작하는 부분 알려 주기, 문서 개선, 코드 기여 모두 환영해요.
[CONTRIBUTING.md](CONTRIBUTING.md)를 먼저 읽어 주세요. 처음이라면 `good first issue` 라벨이 붙은 이슈부터 시작해 보세요.

- 행동 강령: [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)
- 보안 문제 제보: [SECURITY.md](SECURITY.md) (공개 이슈로 올리지 말아 주세요)

### AI와 함께 개발해요

이 프로젝트는 메인테이너가 방향을 정하고 검토하며, [Claude](https://claude.ai)(Anthropic)의 도움을 받아 개발하고 있어요.
AI가 함께 쓴 커밋에는 `Co-Authored-By` 줄이 붙어 있어요. 모든 변경은 테스트와 자동 검토를 거쳐요.

## 프로젝트 운영

한지는 [@daeha76](https://github.com/daeha76)이 관리해요. 로드맵과 병합 결정은 메인테이너가 하고,
기여자 의견을 듣고 이슈에서 공개적으로 논의해요.

"한지" 이름과 로고는 이 프로젝트를 가리킬 때 써 주세요. 포크해서 따로 배포할 때는 사용자가
헷갈리지 않도록 다른 이름을 써 주시길 부탁드려요. (코드 사용은 MIT 라이선스대로 자유로워요.)

## 상표

"한글", "한컴", "HWP", "HWPX"는 주식회사 한글과컴퓨터의 등록 상표예요.
한지는 한글과컴퓨터와 관련이 없고, 보증이나 후원을 받지 않는 독립 프로젝트예요.

## 라이선스

[MIT](LICENSE). 서드파티 고지는 [NOTICE.md](NOTICE.md)를 봐 주세요.
