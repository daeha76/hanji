# Mac App Store 등록 정보

App Store Connect에 넣을 값을 모아 둔 곳이에요. 바뀌면 여기부터 고쳐요.

## 앱 등록 (처음 한 번)

| 항목 | 값 |
|---|---|
| 플랫폼 | macOS |
| 이름 | 한지 (영문 Hanji). 스토어 이름은 App Store Connect 등록 이름을 따름 |
| 기본 언어 | 한국어 |
| 번들 ID | `dev.openhwp.OpenHWP` |
| SKU | `openhwp-mac` |
| App Store Connect 앱 ID | 6848215846 |
| 사용자 액세스 | 전체 액세스 |

## 앱 정보

| 항목 | 값 |
|---|---|
| 부제 (30자) | 맥에서 HWP·HWPX 보고 고쳐요 |
| 카테고리 | 생산성 (보조: 비즈니스) |
| 연령 등급 | 4+ (설문 모두 "없음") |
| 가격 | 무료 |
| 저작권 | © 2026 대하 (daeha76) |
| 개인정보 처리방침 URL | https://github.com/daeha76/hanji/blob/main/docs/privacy.md |
| 지원 URL | https://github.com/daeha76/hanji/issues |
| 마케팅 URL | https://github.com/daeha76/hanji |
| 앱 개인정보 (영양 성분표) | **데이터를 수집하지 않음** |
| 수출 규정 | 표준 외 암호화 없음 (Info.plist `ITSAppUsesNonExemptEncryption = NO`) |

## 프로모션 텍스트 (170자)

한지로 맥에서 HWP·HWPX 문서를 무료로 열고 고치세요. 한컴 단축키를 그대로 쓰고, Finder에서 스페이스바로 미리 볼 수 있어요. 지금은 베타예요.

## 설명

맥에서 HWP·HWPX 문서를 무료로 열고, 편집하고, 저장하는 편집기예요.
Windows 한글이나 유료 서비스 없이 맥에서 바로 한글 문서를 다룰 수 있어요.

주요 기능
• HWP·HWPX 열기·편집·저장: 열린 형식 그대로 저장해요
• 안전한 저장: 저장하기 전에 다시 열어 검증하고, 처음 저장할 때 원본 사본을 남겨요
• 한컴 단축키: 한글(Windows)에서 손에 익은 단축키와 편집 동작을 맞춰 가고 있어요
• 표 편집: 셀 합치기·나누기, 크기 조절, 계산식
• PDF 내보내기·인쇄: 문서를 PDF로 저장하거나 바로 인쇄해요
• Finder 미리보기: 스페이스바로 내용을 보고, 아이콘에 첫 쪽이 보여요
• 오프라인: 인터넷에 접속하지 않고, 문서를 밖으로 보내지 않아요

베타 안내
아직 베타 테스트 단계예요. 기능이 자주 바뀌고 버그가 있을 수 있어요. 중요한 문서는 사본으로 작업해 주세요.

오픈소스
한지는 MIT 라이선스 오픈소스예요. 소스 코드, 버그 제보, 기여는 GitHub에서 할 수 있어요.
https://github.com/daeha76/hanji

고지
한지는 rhwp(MIT, © Edward Kim)를 엔진·편집 화면으로 사용하는 독립 프로젝트예요.
"한글", "한컴", "HWP", "HWPX"는 주식회사 한글과컴퓨터의 등록 상표예요. 한지는 한글과컴퓨터와 관련이 없고, 보증이나 후원을 받지 않아요.

## 키워드 (100바이트, 쉼표)

한글,hwp,hwpx,문서,편집기,워드,뷰어,오픈소스,오피스,맥

## 이번 버전의 새로운 기능

첫 베타 버전이에요. HWP·HWPX 열기·편집·저장, 한컴 단축키, 표 편집, PDF 내보내기·인쇄, Finder 미리보기를 지원해요.

## 심사 메모 (App Review에게)

Hanji (한지) is a free, open-source (MIT) editor for HWP/HWPX documents, the standard Korean word-processor format.
No account or login is required. The app works fully offline and never sends documents anywhere.
To test: open any .hwp or .hwpx file (File > Open), or create a new document (File > New).
Sample documents: https://github.com/daeha76/hanji/tree/main/core/tests/fixtures
The editor UI is bundled HTML/JavaScript shown in a WKWebView and loaded only from the app bundle.

## 스크린샷

맥 스크린샷은 16:10 (2880×1800 권장, 1280×800 이상) 1~10장. `docs/app-store/screenshots/`에 둔다.
`app/tools/store-shot.sh <개발용 Hanji.app> <문서> <결과.png> [dark]`로 만든다(창을 띄우지 않고 편집 화면만 찍음).
예시 문서는 `node app/tools/store-docs.mjs <pkg 경로> <결과.hwp> report|letter`로 만든다(개인 문서를 쓰지 않는다).

| 파일 | 장면 |
|---|---|
| 01-table.png | 표 편집 (성적표) |
| 02-report.png | 업무 보고서 (제목·굵게·색·표) |
| 03-letter.png | 가정통신문 (가운데 정렬·강조) |
| 04-dark.png | 어두운 화면 |
