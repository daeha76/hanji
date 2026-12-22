# 새 세션 인계 (2026-12-15)

새 창에서 이 파일과 [plan.md](../plan.md)부터 읽고 이어서 진행한다.

## 프로젝트 한 줄
OpenHWP — 맥용 HWP/HWPX 편집기. rhwp(MIT) 엔진 + rhwp-studio 에디터 화면을 네이티브 맥 앱(Swift/AppKit, WKWebView)에 넣었다.

## 지켜야 할 것
- 모든 답변·진행 메모·보고는 **한국어**
- 로컬 git만. GitHub 원격 생성·push 금지
- 테스트 샘플은 오픈소스 저장소 것만(개인 파일 금지)
- 확정 결정(D1 Developer ID 서명, D2 새 문서 HWPX, D3 `.orig` 백업 1회, D7 XcodeGen, D8 이름 OpenHWP)은 다시 묻지 않는다. 질문은 최소화하고 권고안으로 진행
- 용량 원칙: 쓸 것만 쓴다

## 구조와 명령
| 위치 | 내용 |
|---|---|
| `core/` | Rust 코어(검증 저장, C FFI). `cargo test` |
| `app/HwpKit/` | Swift 패키지(코어 연결, Quick Look HTML). `cargo build --release`(core) 뒤 `swift test` |
| `app/` | XcodeGen 프로젝트. `xcodegen && xcodebuild -project OpenHWP.xcodeproj -scheme OpenHWP -configuration Release build` |
| `web/build.sh` | rhwp-studio 0.9.2 sparse 체크아웃 → `web/patches/*.patch` 적용 → 오프라인 묶음 `web/dist` |
| `web/patches/0001-…` | 한컴 원래 단축키(데스크톱 앱 전용) |
| `web/patches/0002-…` | 한컴 편집 기능 묶음 1(한 줄 지우기·문단/쪽 이동·문단 여백) |
| `web/patches/0003-…` | 묶음 2(글자색·첨자 순환·날짜 문자열·표 줄 추가/지우기·구역 나누기) |
| `web/patches/0004-…` | 대화상자 밑줄 글자 키(글자만 / Option+글자) + 모달 지킴이(창이 떠 있으면 포커스를 창 안으로, 문서로 키가 새지 않게, Esc 닫기) |
| `web/patches/0005-…` | 표 단축키 묶음(셀 블록 ⌥+방향키 = 선택한 셀만 크기 조절, Shift+방향키 = 블록 넓히기(0010)(여러 칸이면 함께, ↓는 그 줄 높이), 크기 조절 뒤 셀 블록 격자 갱신, ⌘+방향키 = 칸 전체, 이어 누르면 되돌리기 1개·F7/F8·P/L/C/B/F/H/W·Enter·Shift+Esc, 셀 안 Alt+방향키·Ctrl+Tab·합계/평균/곱·Alt+Insert, 표 선택 P/L/C·Ctrl+E·배치, Ctrl+N,T 표 만들기 창) |
| `web/patches/0006-…` | 저장 확인(saved)이 실패해도 내보내기 잠금을 푼다(자동 저장 중 문서가 바뀌면 편집기 전체가 멈추던 문제). 앱 `HwpFileDocument`도 실패 시 release |
| `web/patches/0007-…` | 묶음 3: 보통 모양 ⌥⇧C, 다음/이전 글꼴 ⌥⇧F/G, 이전/다음 커서 위치 ⌃= / ⌃⇧=, 문단 위/아래로 ⌥⇧↑/↓ (본문) |
| `web/patches/0008-…` | 표 안에서 상태 표시줄에 셀 주소(A1, 블록이면 A1:B3) 표시 (데스크톱 전용) |
| `web/patches/0009-…` | 셀 하나 크기 조절(⌥+←/→)이 그 선을 쓰는 셀만 움직이게(여러 줄 이웃·끝 칸·선 넘기·폭 0 칸 합치기), 셀 주소는 보이는 칸 기준 |
| `web/patches/0010-…` | 셀 블록 Shift+방향키 = 블록 넓히기(처음 셀 고정). 예전엔 크기 조절이라 여러 셀을 고르다 표 폭·높이가 바뀌었다. 크기 조절은 ⌥+방향키 |
| `web/patches/0011-…` | 셀 블록(F5) ⌘C/⌘X/⌘V: 셀 모양대로 복사·잘라내기·붙이기(시스템 클립보드에는 TSV, 그새 다른 글을 복사했으면 그 글을 붙임, 한 번의 ⌘Z). 원래 rhwp 는 셀 블록 복사가 없었다 |
| `web/patches/0012-…` | 한컴 도움말(표 메뉴) 기준 재점검 수정: 여러 셀 셀 속성(P)·자릿점·소수점을 고른 셀 모두에, 셀 크기 적용은 그 칸 전체 너비·그 줄 전체 높이, 보호 셀에 키보드로 들어가도 입력 막음, 셀 블록에서 ⌘B·정렬·Ctrl+Shift+A/P 가 블록을 풀지 않음, F5→F3 블록 넓히기, Ctrl+Alt+방향키 셀 크기, 새 표 기본 '셀 단위로 나눔'(긴 표 잘림 방지), 테두리 굵기 0.1~5.0mm·선 종류(원형 점선·이중선 계열·물결선) 추가, 테두리 '바깥쪽'·'안쪽' 단추가 실제로 둘레/안쪽 선만 바꿈 |
| `web/patches/0013-…` | 한컴 표 메뉴에서 빠졌던 기능: 표 자동 채우기(셀 블록 A)·표 뒤집기(T, 줄/칸/대각선·회전)·셀 붙이기 창(끼워 넣기 4방향·덮어 쓰기·내용만·셀 안에 표로)·정렬(키 3개, 글자/숫자/날짜/코드)·문자열↔표·표마당(13가지 서식). 셀 주소·표 식별 공용 모듈 `engine/table-ref.ts`(다른 표 참조 대비, `docs/hancom-table-menu-spec.md`) |
| `web/patches/0014-…` | 표 그리기/지우개: 그은 선으로 셀 나누기·빈 곳 사각형은 새 표 / 선을 따라 지우면 합치기 또는 투명 선. Esc·표 밖 클릭으로 끝 |
| `web/patches/0015-…` | 셀 블록 크기 키를 한컴 도움말 [표 크기 조절]대로: ⌥+방향키 = 한컴 Alt(칸·줄 전체, 이웃 칸·줄이 받아 표 크기 그대로), ⌥⇧+방향키 = 한컴 Shift(그 셀만, 이웃 셀이 받음), ⌘+방향키 = 한컴 Ctrl(칸·줄 전체, 표 크기 변함). Shift+방향키는 블록 넓히기 그대로 |
| `web/patches/0016-…` | 사용자 지정(2026-12-16): ⌥+방향키 = 고른 셀만(이웃 셀이 받음), ⌥⇧+방향키 = 칸·줄 전체(이웃 칸·줄이 받음, 0015의 한컴 Alt 동작). ⌘+방향키·Shift+방향키는 그대로 |
| `web/patches/0018-…` | 표 메뉴 채우기: 표 나누기·표 붙이기, 계산식…, 쉬운 계산식 6종(가로/세로 합계·평균·곱, Ctrl+Shift+H/V/J/B/K/N 과 같은 동작) |
| `web/patches/0040-…` | 문서를 열 때 '로컬 글꼴 감지' 창을 띄우지 않고 바로 감지(기본). 도구 > 환경 설정 > 글꼴 > 로컬 글꼴에서 바로 감지·묻기·대체 글꼴 중 선택 |
| `web/tools/table-tools-check.mjs` | 0013·0014·0018 기능 브라우저 점검 24항목(되돌리기·hwp 다시 열기 포함) |
| `web/tools/table-resize-check.mjs` | 나눈 셀·합친 셀 표에서 셀 하나 크기 조절 무작위 점검 + 되돌리기(실행법은 hancom-keys-check 와 같음) |
| `web/tools/table-full-check.mjs` | 표 기능 전체 점검 45항목(만들기·이동/입력·높이·셀 블록·크기·줄/칸·합치기/나누기·표 나누기/붙이기·캡션·지우기·속성 창·계산·연속 되돌리기·hwp/hwpx 저장 후 다시 열기). 점검 브라우저는 `--disable-frame-rate-limit` 필수(없으면 이 Mac 에서 화면 갱신이 멈춰 셀 주소 점검 등이 실패) |
| `web/tools/table-props-check.mjs` | 한컴 도움말 표 메뉴 기준 2차 점검 41항목(여러 셀 크기·테두리 L/B·바깥쪽/안쪽·머리행 반복·셀/표 속성·블록 서식·블록 계산·자릿점·뒤집기 복사·한컴 표 단축키·새 표 쪽 나눔) |
| `web/tools/table-check-harness.mjs` | 표 점검 공용 틀(헤드리스 브라우저·호스트 흉내·`__t` 도우미·`ONLY` 로 골라 돌리기). table-full-check·table-props-check 가 함께 쓴다 |
| `app/tools/freeze-check.sh` | 개발용 빌드로 실제 앱 멈춤 재현 점검(숨긴 채·점검 전용 저장소). 자동 저장 중 입력 → 복귀 → 닫기 |
| `web/tools/hancom-more-check.mjs` | 묶음 3 브라우저 실제 키 점검(실행법은 hancom-keys-check 와 같음) |
| `web/tools/hancom-keys-check.mjs` | 브라우저 실제 키 입력 점검(실행법은 파일 첫머리) |
| `docs/hancom-shortcuts.md` | 한컴 단축키 335개 vs rhwp-studio 비교표 |

- `--selftest` 멈춤은 고쳐짐(2026-12-15): 원인은 ① 켜져 있는 OpenHWP와 웹 저장소 충돌(점검은 전용 저장소) ② 전용 저장소의 "로컬 글꼴 감지" 안내창(점검 때 자동으로 닫음) ③ macOS가 인자의 파일 경로를 문서로 열기(점검 때 `NSTreatUnknownArgumentsAsOpen` 끔)
- 자동 점검: `OpenHWP.app/Contents/MacOS/OpenHWP --selftest <입력> <출력>` (에디터 로딩→불러오기→저장 바이트→코어 검증→쓰기)
- Studio 테스트: `cd web/.vendor/rhwp-0.9.2/rhwp-studio && node --test tests/*.test.ts` — 기존 실패 약 30개는 sparse 체크아웃에 없는 글꼴·샘플 때문. **변경 전후 실패 목록 비교로 판정**
- 설치본: `~/Applications/OpenHWP.app` (Release 빌드를 ditto로 복사 후 lsregister)

## 다음 작업 후보 (우선순위 순)
1. 사용자 실기 확인 결과 반영: 한글 입력 상태에서 ⌃N→T 시 'ㅅ'이 본문에 찍히는지
2. 한컴 기능 구현 — 후보 20개 중 묶음 1(1~5번)·묶음 2(6~10번) 완료. 다음 권고 11~15번(보통 모양, 다음/이전 글꼴, 이전/다음 커서 위치, 문단 위/아래 이동, 표 셀 이동). 글자색·날짜 형식은 패러렐즈 한글과 값 비교 필요, **한 세션에 한 묶음**. 묶음마다 구현 → 패러렐즈 한글과 결과 비교 → 커밋
3. 개체(그림·도형) 상태의 한 글자 키(G/U 등) 연결 — 표·셀 블록 키는 패치 0005 완료
4. 문서 열기가 느림(작은 문서도 3~4초, 첫 실행 최대 12초) — 원인 조사
5. S5 PDF 내보내기, S6 한컴 호환성 확인, Developer ID 인증서·공증, 유니버설 빌드

## 주의
- rhwp는 매우 활발히 바뀐다. 기능을 우리 패치로 많이 쌓으면 버전 올릴 때마다 충돌 → 장기적으로 업스트림 기여 검토(단, push 금지 원칙이라 사용자 결정 필요)
- rhwp 저장소 자체 규칙(CLAUDE.md/AGENTS.md)은 업스트림 PR 기준이다. 로컬 패치 작업에 그 PR 게이트 전체를 적용할 필요는 없다
