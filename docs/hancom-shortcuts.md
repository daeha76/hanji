# 한컴 한글(Windows 2020~2024) 단축키 vs rhwp-studio 0.9.2 비교

조사일: 2026-12-14 · 코드 수정 없음(읽기·조사만)

## 출처

- **H24** 한컴오피스 2024 한/글 도움말 「단축키 일람」: https://help.hancom.com/hoffice130/ko-KR/Hwp/view/toolbar/shortcut(table).htm
- **H22** 한컴오피스 2022: https://help.hancom.com/hoffice120/ko-KR/Hwp/view/toolbar/shortcut(table).htm
- **H20** 한컴오피스 2020: https://help.hancom.com/hoffice110/ko-KR/Hwp/view/toolbar/shortcut(table).htm
- **HMAC** (참고 열) 한컴오피스 Mac 한/글 「자주 사용하는 단축키」: http://help.hancom.com/hoffice_mac/ko_kr/hwp/view/toolbar/shortcut(table).htm
- **APPLE** Mac 키보드 단축키(Apple 지원): https://support.apple.com/ko-kr/102650
- 표의 행은 H24 본문 표(HTML 주석으로 숨겨진 행 제외) 334개 + H20·H22에만 있는 1개. 세 버전 차이는 아래 "버전 차이"에 정리.
- rhwp 근거 파일: `command/shortcut-map.ts`, `engine/input-handler-keyboard.ts`(chordMapK/M/V/G, F3/F5/F11, Tab/Esc 등), `command/contextual-shortcut.ts`, `engine/navigation-keymap.ts`, `command/commands/*.ts`, `main.ts`

### 버전 차이 (H20/H22 → H24)

- 찾기: H20·H22 `Ctrl+Q,F / Ctrl+F / F2` → H24 `찾기 Ctrl+Q,F` + `탐색 Ctrl+F`(작업 창) 분리
- H24 신설: 이전/다음 커서 위치로 이동 `Ctrl+=` / `Ctrl+Shift+=`, 한중일 통합 확장 한자-B `Shift+Alt+F10`
- H24에서 빠짐(주석 처리): 인명 한자로 바꾸기 `Ctrl+Alt+F10`, 호환 문서 `Ctrl+N,D`
- 매크로 표기: H20·H22 `Alt+Shift+1, Alt+1` 식 → H24 `Alt+Shift+1~10, -` / `Alt+1~10, -`
- 명칭만 다름: 다단 설정 나누기→단 설정 나누기, 메일 머지 표시 달기→메일 머지 필드 넣기

### 읽는 법

- 2026-12-15 이후 OpenHWP에서 새로 만든 기능은 **OpenHWP 구현(패치 번호)** 으로 표시한다(데스크톱 앱 전용).
- 상태 4분류: **그대로 지원** / **다른 키로 옮겨짐** / **커맨드는 있으나 단축키 없음**(커맨드 id) / **기능 자체 없음**. 코드로 끝까지 확인 못 한 4건은 **미확인**.
- "부분:"은 한컴 키 여러 개 중 일부만 연결된 경우(분류는 그대로 지원).
- rhwp의 `Ctrl`은 `ctrlKey || metaKey`로 매칭돼, 맥에서는 `⌘`로도 눌린다(`matchShortcut`).
- `[ ]` 안은 한컴 문서가 적은 작업 상태. 맨 오른쪽 열은 한컴 Mac판의 같은 기능 키(참고용, 이름 매칭 실패 시 미확인).

## 비교표

| 범주 | 기능 | 한컴 단축키 | rhwp 상태 | 출처 | 한컴 Mac판 키(참고) |
|---|---|---|---|---|---|
| 입력 | 빈칸 삽입 | SpaceBar | **그대로 지원** | H20·H22·H24 | SpaceBar |
| 입력 | 문단 나누기 | Enter | **그대로 지원** | H20·H22·H24 | Return |
| 이동/선택 | 한 글자 왼쪽으로 | ← | **그대로 지원** | H20·H22·H24 | ← |
| 이동/선택 | 한 글자 오른쪽으로 | → | **그대로 지원** | H20·H22·H24 | → |
| 이동/선택 | 한 줄 아래로 | ↓ | **그대로 지원** | H20·H22·H24 | ↓ |
| 이동/선택 | 한 줄 위로 | ↑ | **그대로 지원** | H20·H22·H24 | ↑ |
| 이동/선택 | 한 단어 오른쪽으로 | Ctrl+→ | **다른 키로 옮겨짐** — 맥 플랫폼에선 ⌥+→ (Windows는 Ctrl+→ 그대로). 맥에서 Ctrl/⌘+→는 줄 끝으로 이동. 한컴 맥판도 ⌥+→ | H20·H22·H24 | ⌥+→ |
| 이동/선택 | 한 단어 오른쪽으로 (문단 나눔, 줄 나눔 포함) | Alt+Shift+→ | **기능 자체 없음** — 맥에선 ⌥+⇧+←/→가 단어 단위 *선택*으로 동작(이동 아님) | H20·H22·H24 | ⌥+→ |
| 이동/선택 | 한 단어 왼쪽으로 | Ctrl+← | **다른 키로 옮겨짐** — 맥 플랫폼에선 ⌥+← (Windows는 Ctrl+← 그대로). 맥에서 Ctrl/⌘+←는 줄 처음으로 이동. 한컴 맥판도 ⌥+← | H20·H22·H24 | ⌥+← |
| 이동/선택 | 한 단어 왼쪽으로 (문단 나눔, 줄 나눔 포함) | Alt+Shift+← | **기능 자체 없음** — 맥에선 ⌥+⇧+←/→가 단어 단위 *선택*으로 동작(이동 아님) | H20·H22·H24 | ⌥+← |
| 이동/선택 | 한 문단 아래로 | Ctrl+↓ | **그대로 지원** — Ctrl+↑/↓(handleCtrlKey). 맥 ⌘+↑/↓는 문서 처음/끝으로 동작 — 한컴 맥판은 ⌘+↑/↓=문단 이동 | H20·H22·H24 | ⌘+↓ |
| 이동/선택 | 한 문단 위로 | Ctrl+↑ | **그대로 지원** — Ctrl+↑/↓(handleCtrlKey). 맥 ⌘+↑/↓는 문서 처음/끝으로 동작 — 한컴 맥판은 ⌘+↑/↓=문단 이동 | H20·H22·H24 | ⌘+↑ |
| 이동/선택 | 왼쪽 단으로 | Ctrl+Alt+← | **기능 자체 없음** | H20·H22·H24 | ⌃+⌥+← |
| 이동/선택 | 오른쪽 단으로 | Ctrl+Alt+→ | **기능 자체 없음** | H20·H22·H24 | ⌃+⌥+→ |
| 이동/선택 | 줄 처음으로 | Home | **그대로 지원** | H20·H22·H24 | ⌘+←/Home |
| 이동/선택 | 줄 끝으로 | End | **그대로 지원** | H20·H22·H24 | ⌘+→/End |
| 이동/선택 | 문단 처음으로 | Alt+Home | **OpenHWP 구현(패치 0002)** — nav:paragraph-start (표 셀 안 포함) | H20·H22·H24 | ⌥+⌘+←/⌥+Home |
| 이동/선택 | 문단 끝으로 | Alt+End | **OpenHWP 구현(패치 0002)** — nav:paragraph-end (표 셀 안 포함) | H20·H22·H24 | ⌥+⌘+→/⌥+End |
| 이동/선택 | 화면 첫 줄로 | Ctrl+Home | **기능 자체 없음** — 키 의미 다름: rhwp Ctrl+Home/End = 문서 처음/끝 | H20·H22·H24 | 미확인 |
| 이동/선택 | 화면 끝줄로 | Ctrl+End | **기능 자체 없음** — 키 의미 다름: rhwp Ctrl+Home/End = 문서 처음/끝 | H20·H22·H24 | 미확인 |
| 이동/선택 | 한 화면 앞으로 | Page Up | **그대로 지원** | H20·H22·H24 | 미확인 |
| 이동/선택 | 한 화면 뒤로 | Page Down | **그대로 지원** | H20·H22·H24 | 미확인 |
| 이동/선택 | 한 쪽 앞으로 | Alt+Page Up | **OpenHWP 구현(패치 0002)** — nav:page-prev | H20·H22·H24 | ⌥+Page Up/⌘+⌥+↑ |
| 이동/선택 | 한 쪽 뒤로 | Alt+Page Down | **OpenHWP 구현(패치 0002)** — nav:page-next | H20·H22·H24 | ⌥+Page Down/⌘+⌥+↓ |
| 이동/선택 | 문서의 처음으로 | Ctrl+Page Up | **다른 키로 옮겨짐** — Ctrl+Home / Ctrl+End (문서 처음/끝). Ctrl+PgUp/PgDn 무처리 | H20·H22·H24 | ⌘+Page Up/⌘+⇧+↑ |
| 이동/선택 | 문서의 끝으로 | Ctrl+Page Down | **다른 키로 옮겨짐** — Ctrl+Home / Ctrl+End (문서 처음/끝). Ctrl+PgUp/PgDn 무처리 | H20·H22·H24 | ⌘+Page Down/⌘+⇧+↓ |
| 편집 | 뒷글자 지우기 | Delete | **그대로 지원** | H20·H22·H24 | fn+Delete |
| 편집 | 앞글자 지우기 | BackSpace | **그대로 지원** | H20·H22·H24 | Delete |
| 편집 | 한 단어 지우기 | Ctrl+T/Ctrl+Delete | **그대로 지원** — 부분: Ctrl+Delete만. Ctrl+T 없음 | H20·H22·H24 | ⌘+T/⌘+Delete |
| 편집 | 앞 단어 지우기 | Ctrl+BackSpace | **그대로 지원** — 맥: ⌥+Backspace=단어, ⌘+Backspace=줄 처음까지 삭제 | H20·H22·H24 | ⌃+Delete |
| 편집 | 한 줄 지우기 | Ctrl+Y | **OpenHWP 구현(패치 0002)** — edit:delete-line. 데스크톱에서 Ctrl+Y 다시 실행은 뺌(다시 실행은 Ctrl+Shift+Z) | H20·H22·H24 | ⌃+Y |
| 편집 | 줄 뒤 지우기 | Alt+Y | **OpenHWP 구현(패치 0002)** — edit:delete-to-line-end | H20·H22·H24 | ⌥+Y |
| 파일 | 새 문서 | Alt+N | **그대로 지원** — file:new-doc | H20·H22·H24 | ⌘+N |
| 파일 | 새 탭 | Ctrl+Alt+T | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 파일 | 문서마당 | Ctrl+Alt+N | **기능 자체 없음** | H20·H22·H24 | ⌃+⌥+N |
| 파일 | 불러오기 | Alt+O | **다른 키로 옮겨짐** — Ctrl+O (file:open). 한컴 Ctrl+O는 문서 끼워 넣기 | H20·H22·H24 | ⌘+O |
| 파일 | 저장하기 | Alt+S/Ctrl+S | **그대로 지원** — 부분: Ctrl+S만. Alt+S 미연결 (file:save) | H20·H22·H24 | ⌘+S |
| 파일 | 다른 이름으로 저장하기 | Alt+V | **다른 키로 옮겨짐** — Ctrl+Shift+S (file:save-as). Alt+V는 rhwp에서 Alt+V,T(투명 선) chord 시작키로 점유 | H20·H22·H24 | ⌘+⇧+S |
| 파일 | 문서 정보 | Ctrl+Q,I/Ctrl+Q,D | **기능 자체 없음** | H20·H22·H24 | ⌃+Q,I |
| 파일 | 인쇄 | Alt+P/Ctrl+P | **그대로 지원** — 부분: Ctrl+P만. Alt+P 미연결 (file:print) | H20·H22·H24 | ⌘+P |
| 파일 | 끝 | Alt+X | **기능 자체 없음** | H20·H22·H24 | ⌘+Q |
| 파일 | 문서 닫기 | Ctrl+F4 | **기능 자체 없음** | H20·H22·H24 | ⌘+W |
| 파일 | 필드 그룹 반복하기 | Ctrl+G,R | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 파일 | 필드 그룹 삭제하기 | Ctrl+G,D | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 파일(미리 보기) | 편집 용지 [[파일-미리 보기] 상태] | F7 | **기능 자체 없음** — 미리 보기 전용 모드 없음(인쇄 미리보기는 별도 창, 이 키 처리 없음) | H20·H22·H24 | fn+F7 |
| 파일(미리 보기) | 인쇄 [[파일-미리 보기] 상태] | Alt+P/Ctrl+P | **기능 자체 없음** — 미리 보기 전용 모드 없음(인쇄 미리보기는 별도 창, 이 키 처리 없음) | H20·H22·H24 | ⌘+P |
| 파일(미리 보기) | 앞 쪽/다음 쪽 [[파일-미리 보기] 상태] | Page Up/Page Down | **기능 자체 없음** — 미리 보기 전용 모드 없음(인쇄 미리보기는 별도 창, 이 키 처리 없음) | H20·H22·H24 | 미확인 |
| 파일(미리 보기) | 문서의 처음으로 [[파일-미리 보기] 상태] | Ctrl+Page Up | **기능 자체 없음** — 미리 보기 전용 모드 없음(인쇄 미리보기는 별도 창, 이 키 처리 없음) | H20·H22·H24 | ⌘+Page Up/⌘+⇧+↑ |
| 파일(미리 보기) | 문서의 끝으로 [[파일-미리 보기] 상태] | Ctrl+Page Down | **기능 자체 없음** — 미리 보기 전용 모드 없음(인쇄 미리보기는 별도 창, 이 키 처리 없음) | H20·H22·H24 | ⌘+Page Down/⌘+⇧+↓ |
| 파일(미리 보기) | 현재 쪽(맞쪽 보기에서는 오른쪽) [[파일-미리 보기] 상태] | Ctrl+Enter | **기능 자체 없음** — 미리 보기 전용 모드 없음(인쇄 미리보기는 별도 창, 이 키 처리 없음) | H20·H22·H24 | 미확인 |
| 파일(미리 보기) | 화면 인쇄 확대/축소 [[파일-미리 보기] 상태] | (Num)+/- | **기능 자체 없음** — 미리 보기 전용 모드 없음(인쇄 미리보기는 별도 창, 이 키 처리 없음) | H20·H22·H24 | 미확인 |
| 파일(미리 보기) | 편집 용지 여백 보기 [[파일-미리 보기] 상태] | . (마침표) | **기능 자체 없음** — 미리 보기 전용 모드 없음(인쇄 미리보기는 별도 창, 이 키 처리 없음) | H20·H22·H24 | 미확인 |
| 파일(미리 보기) | 편집 용지 보기 [[파일-미리 보기] 상태] | , (쉼표) | **기능 자체 없음** — 미리 보기 전용 모드 없음(인쇄 미리보기는 별도 창, 이 키 처리 없음) | H20·H22·H24 | 미확인 |
| 편집 | 되돌리기 | Ctrl+Z | **그대로 지원** | H20·H22·H24 | ⌘+Z |
| 편집 | 다시 실행 | Ctrl+Shift+Z | **그대로 지원** | H20·H22·H24 | ⌘+⇧+Z |
| 편집 | 오려 두기 | Ctrl+X/Shift+Delete | **그대로 지원** — 부분: Ctrl+X만. Shift+Delete 없음 | H20·H22·H24 | ⌘+X |
| 편집 | 복사하기 | Ctrl+C/Ctrl+Insert | **그대로 지원** — 부분: Ctrl+C만. Ctrl+Insert 없음 | H20·H22·H24 | ⌘+C |
| 편집 | 붙이기 | Ctrl+V/Shift+Insert | **그대로 지원** — 부분: Ctrl+V만. Shift+Insert 없음 | H20·H22·H24 | ⌘+V |
| 편집 | 골라 붙이기 | Ctrl+Alt+V | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 편집 | 모양 복사 | Alt+C | **그대로 지원** — edit:format-copy (블록·셀 블록에서 다시 누르면 붙이기) | H20·H22·H24 | ⌥+C |
| 편집 | 복사한 모양 붙이기(일반 편집 상태) | F3/F4→Alt+C | **그대로 지원** — edit:format-copy (블록·셀 블록에서 다시 누르면 붙이기) | H20·H22·H24 | ⌥+C |
| 편집 | 복사한 모양 붙이기(표 편집 상태) | F5→Alt+C | **그대로 지원** — edit:format-copy (블록·셀 블록에서 다시 누르면 붙이기) | H20·H22·H24 | ⌥+C |
| 편집 | 지우기 | Ctrl+E | **그대로 지원** | H20·H22·H24 | ⌘+E |
| 편집 | 모두 선택 | Ctrl+A | **그대로 지원** | H20·H22·H24 | ⌘+A |
| 이동/선택 | 블록 설정 | F3 | **그대로 지원** — F3 블록 모드 | H20·H22·H24 | fn+F3 |
| 이동/선택 | 낱말 블록 | F3, 2번 | **그대로 지원** — F3 반복 단계가 다름: 1회 낱말→2회 문장→3회 문단→… (cursor.expandSelection) | H20·H22·H24 | fn+F3, 2번 |
| 이동/선택 | 한 문단 블록 | F3, 3번 | **그대로 지원** — F3 반복 단계가 다름: 1회 낱말→2회 문장→3회 문단→… (cursor.expandSelection) | H20·H22·H24 | fn+F3, 3번 |
| 이동/선택 | 문서 전체 블록 | F3, 4번 | **그대로 지원** — F3 반복 단계가 다름: 1회 낱말→2회 문장→3회 문단→… (cursor.expandSelection) | H20·H22·H24 | fn+F3, 4번 |
| 이동/선택 | 원하는 만큼 블록 설정 | Shift+←/→ | **그대로 지원** | H20·H22·H24 | ⇧+←/→ |
| 이동/선택 | 커서부터 줄 처음/끝까지 블록 설정 | Shift+Home/End | **그대로 지원** | H20·H22·H24 | ⇧+Home/End / ⇧+⌘+←/→ |
| 편집 | 문단 위로 이동 | Alt+Shift+↑ | **OpenHWP 구현(패치 0007)** — ⌥⇧↑/↓ 본문 문단(선택 시 걸친 문단들) 한 칸씩, 문단 모양 유지. 표·글상자 안·첫 문단은 아직 | H20·H22·H24 | ⌥+⇧+↑ |
| 편집 | 문단 아래로 이동 | Alt+Shift+↓ | **기능 자체 없음** | H20·H22·H24 | ⌥+⇧+↓ |
| 편집 | 찾기 | Ctrl+Q,F | **커맨드는 있으나 단축키 없음** — edit:find — Ctrl+Q,F 미연결(Ctrl+F로 열림) | H24 (H20·H22는 "찾기 Ctrl+Q,F/Ctrl+F/F2") | ⌘+F |
| 편집 | 탐색 | Ctrl+F | **기능 자체 없음** — 탐색 작업 창 없음. rhwp Ctrl+F = 찾기(edit:find, 한컴 2020/2022 정의와 같음) | H24 | 미확인 |
| 편집 | 찾아 바꾸기 | Ctrl+F2/Ctrl+Q,A/Ctrl+H | **그대로 지원** — 부분: Ctrl+F2만. Ctrl+H·Ctrl+Q,A 미연결 (edit:find-replace) | H20·H22·H24 | ⇧+⌘+H |
| 편집 | 다시 찾기 | Ctrl+L | **그대로 지원** | H20·H22·H24 | ⌘+G |
| 편집 | 거꾸로 찾기 | Ctrl+Q,L | **기능 자체 없음** | H20·H22·H24 | ⌘+⇧+G |
| 편집 | 찾아가기 | Alt+G | **그대로 지원** | H20·H22·H24 | ⌥+G |
| 편집 | 한글로 바꾸기 | Alt+F9 | **기능 자체 없음** | H20·H22·H24 | ⌥+fn+F9 |
| 편집 | 간체/번체 바꾸기 | Alt+Shift+F9 | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 편집 | 고치기 | Ctrl+N,K | **커맨드는 있으나 단축키 없음** — field:edit (누름틀 고치기만). shortcutLabel은 Ctrl+M,K지만 chordMapM에 k 없음 → 실제 미동작 | H20·H22·H24 | 미확인 |
| 이동/선택 | 이전 커서 위치로 이동 | Ctrl+= | **OpenHWP 구현(패치 0007)** — 맥은 ⌃= (⌘= 는 확대 그대로). 두 문단 이상·다른 표/셀로 옮긴 위치를 기록 | H24 | 미확인 |
| 이동/선택 | 다음 커서 위치로 이동 | Ctrl+Shift+= | **OpenHWP 구현(패치 0007)** — 맥은 ⌃⇧= | H24 | 미확인 |
| 보기 | 문단 부호 보이기/숨기기 | Ctrl+G,T | **그대로 지원** | H20·H22·H24 | 미확인 |
| 보기 | 조판 부호 보이기/숨기기 | Ctrl+G,C | **그대로 지원** | H20·H22·H24 | 미확인 |
| 보기 | 화면 확대 쪽 맞춤 | Ctrl+G,P | **그대로 지원** | H20·H22·H24 | ⌃+G,P |
| 보기 | 화면 확대 폭 맞춤 | Ctrl+G,W | **그대로 지원** | H20·H22·H24 | ⌃+G,W |
| 보기 | 화면 확대 100% | Ctrl+G,Q | **그대로 지원** | H20·H22·H24 | ⌃+G,Q |
| 보기 | 화면 확대/축소 | Shift+(Num)+/- | **다른 키로 옮겨짐** — Ctrl+= / Ctrl+- (view:zoom-in/out), Ctrl+0 = 100% | H20·H22·H24 | ⇧+(Num)+/- / ⌘+⇧++/- |
| 보기 | 쪽 윤곽 | Ctrl+G,L | **기능 자체 없음** | H20·H22·H24 | ⌃+G,L |
| 보기 | 전체 화면 | Ctrl+G,Z | **기능 자체 없음** | H20·H22·H24 | ⌃+⌘+F |
| 보기 | 창 전환 | Alt+Tab | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 보기 | 문서 탭 순환 | Ctrl+Tab | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 보기 | 모두 아이콘으로 | Ctrl+W,M | **기능 자체 없음** | H20·H22·H24 | ⌘+H |
| 보기 | 탐색 | Ctrl+F | **기능 자체 없음** — 탐색 작업 창 없음 | H24 | 미확인 |
| 보기 | 화면 이동 [편집 화면 분할 상태] | Ctrl+W,N | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 상용구 등록 | F3 → Alt+I | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 상용구 실행 | 첫글자, Alt+I | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 상용구 내용 보기 | Ctrl+F3 | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 문자표 | Ctrl+F10 | **다른 키로 옮겨짐** — Alt+F10 (insert:symbols) | H20·H22·H24 | ⌘+fn+F10 |
| 입력 | 한글을 한자로 변환 | F9 | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 한자를 한글로 변환 | Alt+F9 | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 한자 단어 등록 | Ctrl+Alt+F9 | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 한자 부수/총획수 | Ctrl+F9 | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 한자 새김 입력 | Ctrl+Shift+F9 | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 날짜/시간 문자열 | Ctrl+K,D | **OpenHWP 구현(패치 0003)** — insert:date-string (형식 고정: 2026년 12월 15일 화요일) | H20·H22·H24 | ⌃+K,D |
| 입력 | 날짜/시간 코드 | Ctrl+K,C | **기능 자체 없음** | H20·H22·H24 | ⌃+K,C |
| 입력 | 날짜/시간 형식 | Ctrl+K,F | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 각주 | Ctrl+N,N | **다른 키로 옮겨짐** — Ctrl+M,N (insert:footnote) | H20·H22·H24 | ⌃+N,N |
| 입력 | 미주 | Ctrl+N,E | **커맨드는 있으나 단축키 없음** — insert:endnote | H20·H22·H24 | ⌃+N,E |
| 입력 | 그림 | Ctrl+N,I | **커맨드는 있으나 단축키 없음** — insert:image | H20·H22·H24 | ⌃+N,I |
| 입력 | 글상자 | Ctrl+N,B | **커맨드는 있으나 단축키 없음** — insert:textbox | H20·H22·H24 | ⌃+N,B |
| 입력 | 수식 | Ctrl+N,M | **다른 키로 옮겨짐** — Ctrl+M,M (insert:equation) | H20·H22·H24 | ⌃+N,M |
| 입력 | 문단 띠 | Ctrl+N,L | **기능 자체 없음** | H20·H22·H24 | ⌃+N,L |
| 입력 | 캡션 넣기 | Ctrl+N,C | **커맨드는 있으나 단축키 없음** — insert:caption-toggle | H20·H22·H24 | ⌃+N,C |
| 입력 | 책갈피 | Ctrl+K,B | **그대로 지원** — insert:bookmark | H20·H22·H24 | ⌃+K,B |
| 입력 | 책갈피 바로 넣기(위치 기억) | Ctrl+K,1,2,...,9,0 | **기능 자체 없음** | H20·H22·H24 | ⌃+K,1,2,...,9,0 |
| 입력 | 기억된 책갈피 위치로 이동 | Ctrl+Q,1,2,...,9,0 | **기능 자체 없음** | H20·H22·H24 | ⌃+Q,1,2,...,9,0 |
| 입력 | 하이퍼링크 | Ctrl+K,H | **그대로 지원** — insert:hyperlink | H20·H22·H24 | ⌃+K,H |
| 입력 | 하이퍼링크 뒤로 | Ctrl+Q,B | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 하이퍼링크 앞으로 | Ctrl+Q,R | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 상호 참조 | Ctrl+K,R | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 필드 입력 | Ctrl+K,E | **커맨드는 있으나 단축키 없음** — insert:field — shortcutLabel Ctrl+K+E지만 chordMapK에 e 없음 → 실제 미동작 | H20·H22·H24 | 미확인 |
| 입력 | 문서 끼워 넣기 | Ctrl+O | **기능 자체 없음** — 키 충돌: rhwp Ctrl+O = 불러오기 | H20·H22·H24 | 미확인 |
| 입력 | OLE 개체 삽입 | Ctrl+N,O | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 한중일 통합 확장 한자-B 입력 | 코드 값을 입력한 상태에서 Shift+Alt+F10 | **기능 자체 없음** | H24 | 미확인 |
| 표 | 표 자동 채우기 [셀 블록 상태] | A | **기능 자체 없음** | H20·H22·H24 | A |
| 개체 | 개체 속성 [개체를 선택한 상태(공통 단축키)] | P | **그대로 지원** — format:object-properties | H20·H22·H24 | P |
| 개체 | 오려 두기 [개체를 선택한 상태(공통 단축키)] | Ctrl+X/Shift+Delete | **그대로 지원** — 부분: Ctrl 조합만. Shift+Delete/Ctrl+Insert 없음 | H20·H22·H24 | ⌘+X |
| 개체 | 복사하기 [개체를 선택한 상태(공통 단축키)] | Ctrl+C/Ctrl+Insert | **그대로 지원** — 부분: Ctrl 조합만. Shift+Delete/Ctrl+Insert 없음 | H20·H22·H24 | ⌘+C |
| 개체 | 지우기 [개체를 선택한 상태(공통 단축키)] | Ctrl+E | **그대로 지원** — edit:delete | H20·H22·H24 | ⌘+E |
| 개체 | 맨 앞으로 [개체를 선택한 상태(공통 단축키)] | Shift+Page Up | **커맨드는 있으나 단축키 없음** — insert:arrange-front (Shift+PgUp은 화면 스크롤로 먼저 소비) | H20·H22·H24 | ⇧+Page Up |
| 개체 | 맨 뒤로 [개체를 선택한 상태(공통 단축키)] | Shift+Page Down | **커맨드는 있으나 단축키 없음** — insert:arrange-back (Shift+PgDn은 화면 스크롤로 먼저 소비) | H20·H22·H24 | ⇧+Page Down |
| 개체 | 개체 묶기 [개체를 선택한 상태(공통 단축키)] | G | **커맨드는 있으나 단축키 없음** — insert:group-shapes | H20·H22·H24 | G |
| 개체 | 개체 풀기 [개체를 선택한 상태(공통 단축키)] | U | **커맨드는 있으나 단축키 없음** — insert:ungroup-shapes | H20·H22·H24 | U |
| 개체 | 글 앞으로 [개체를 선택한 상태(공통 단축키)] | Shift+Home | **기능 자체 없음** | H20·H22·H24 | ⇧+Home |
| 개체 | 글 뒤로 [개체를 선택한 상태(공통 단축키)] | Shift+End | **기능 자체 없음** | H20·H22·H24 | ⇧+End |
| 개체 | 캡션 넣기 [개체를 선택한 상태(공통 단축키)] | Ctrl+N,C | **커맨드는 있으나 단축키 없음** — insert:caption-toggle | H20·H22·H24 | ⌃+N,C |
| 개체 | 하이퍼링크 [개체를 선택한 상태(공통 단축키)] | Ctrl+K,H | **그대로 지원** — 부분: Ctrl+K,H 자체는 동작하나 개체 선택이 먼저 해제됨 | H20·H22·H24 | ⌃+K,H |
| 개체 | 선 속성 [개체를 선택한 상태(공통 단축키)] | L | **커맨드는 있으나 단축키 없음** — format:object-properties (선 탭 바로 열기 없음) | H20·H22·H24 | L |
| 개체 | 개체 이동 [개체를 선택한 상태(공통 단축키)] | 방향키(↑←↓→) | **그대로 지원** — 방향키 이동 / Shift+방향키 크기 | H20·H22·H24 | 방향키(↑←↓→) |
| 개체 | 개체 크기 조정 [개체를 선택한 상태(공통 단축키)] | Shift+방향키 | **그대로 지원** — 방향키 이동 / Shift+방향키 크기 | H20·H22·H24 | ⇧+방향키 |
| 개체 | 다음 개체 선택 [개체를 선택한 상태(공통 단축키)] | Tab | **기능 자체 없음** | H20·H22·H24 | Tab |
| 개체 | 이전 개체 선택 [개체를 선택한 상태(공통 단축키)] | Shift+Tab | **기능 자체 없음** | H20·H22·H24 | ⇧+Tab |
| 개체 | 본문 상용구 등록 [개체를 선택한 상태(공통 단축키)] | Alt+I | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 개체 | 상용구 실행 [개체를 선택한 상태(공통 단축키)] | 첫 글자, Alt+I | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 개체 | 배경 [그리기, 글상자를 선택한 상태] | C | **커맨드는 있으나 단축키 없음** — format:object-properties (채우기 탭 바로 열기 없음) | H20·H22·H24 | C |
| 개체 | 글상자 편집 [글상자를 선택한 상태] | Enter | **그대로 지원** — 글상자 Enter → 내부 편집 | H20·H22·H24 | Return |
| 개체(수식 편집기) | 위 첨자 [수식 편집 대화 상자] | Shift+6 | **그대로 지원** — 수식 스크립트 창에 ^ / _ 문자 입력으로 동일 효과 | H20·H22·H24 | ⇧+6 |
| 개체(수식 편집기) | 아래 첨자 [수식 편집 대화 상자] | Shift+- | **그대로 지원** — 수식 스크립트 창에 ^ / _ 문자 입력으로 동일 효과 | H20·H22·H24 | ⇧+- |
| 개체(수식 편집기) | 장식 기호 [수식 편집 대화 상자] | Ctrl+D | **기능 자체 없음** — 수식 편집기에 템플릿 삽입 단축키 없음 | H20·H22·H24 | ⌃+D |
| 개체(수식 편집기) | 분수 [수식 편집 대화 상자] | Ctrl+O | **기능 자체 없음** — 수식 편집기에 템플릿 삽입 단축키 없음 | H20·H22·H24 | ⌃+O |
| 개체(수식 편집기) | 근호 [수식 편집 대화 상자] | Ctrl+R | **기능 자체 없음** — 수식 편집기에 템플릿 삽입 단축키 없음 | H20·H22·H24 | ⌃+R |
| 개체(수식 편집기) | 합 기호 [수식 편집 대화 상자] | Ctrl+S | **기능 자체 없음** — 수식 편집기에 템플릿 삽입 단축키 없음 | H20·H22·H24 | ⌃+S |
| 개체(수식 편집기) | 적분 [수식 편집 대화 상자] | Ctrl+I | **기능 자체 없음** — 수식 편집기에 템플릿 삽입 단축키 없음 | H20·H22·H24 | ⌃+I |
| 개체(수식 편집기) | 극한 [수식 편집 대화 상자] | Ctrl+L | **기능 자체 없음** — 수식 편집기에 템플릿 삽입 단축키 없음 | H20·H22·H24 | ⌃+L |
| 개체(수식 편집기) | 상호 관계 [수식 편집 대화 상자] | Ctrl+E | **기능 자체 없음** — 수식 편집기에 템플릿 삽입 단축키 없음 | H20·H22·H24 | ⌃+E |
| 개체(수식 편집기) | 괄호 [수식 편집 대화 상자] | Ctrl+9 | **기능 자체 없음** — 수식 편집기에 템플릿 삽입 단축키 없음 | H20·H22·H24 | ⌃+9 |
| 개체(수식 편집기) | 경우 [수식 편집 대화 상자] | Ctrl+0 | **기능 자체 없음** — 수식 편집기에 템플릿 삽입 단축키 없음 | H20·H22·H24 | ⌃+0 |
| 개체(수식 편집기) | 세로 쌓기 [수식 편집 대화 상자] | Ctrl+P | **기능 자체 없음** — 수식 편집기에 템플릿 삽입 단축키 없음 | H20·H22·H24 | ⌃+P |
| 개체(수식 편집기) | 행렬 [수식 편집 대화 상자] | Ctrl+M | **기능 자체 없음** — 수식 편집기에 템플릿 삽입 단축키 없음 | H20·H22·H24 | ⌃+M |
| 개체(수식 편집기) | 줄 바꿈 [수식 편집 대화 상자] | Enter | **그대로 지원** — 스크립트 textarea 줄 바꿈 | H20·H22·H24 | Return |
| 개체(수식 편집기) | 도움말 [수식 편집 대화 상자] | F1 | **기능 자체 없음** | H20·H22·H24 | ⌘+⇧+? |
| 개체(수식 편집기) | 넣기 [수식 편집 대화 상자] | Shift+Esc | **다른 키로 옮겨짐** — Ctrl+Enter (equation-editor-dialog). Esc는 취소 | H20·H22·H24 | ⇧+Esc |
| 서식(글자) | 글자 모양 | Alt+L | **그대로 지원** | H20·H22·H24 | ⌘+L |
| 서식(문단) | 문단 모양 | Alt+T | **그대로 지원** | H20·H22·H24 | ⌘+T |
| 서식(문단 번호/개요) | 문단 번호 모양 | Ctrl+K,N | **그대로 지원** | H20·H22·H24 | ⌃+K,N |
| 서식(스타일) | 스타일 | F6 | **그대로 지원** | H20·H22·H24 | fn+F6 |
| 서식(문단 번호/개요) | 문단 번호 속성 삽입/해제 | Ctrl+Shift+Insert | **커맨드는 있으나 단축키 없음** — format:toggle-numbering | H20·H22·H24 | ⌃+⇧+I |
| 서식(문단 번호/개요) | 문단 번호 새 번호로 시작 | Alt+Shift+Insert | **기능 자체 없음** | H20·H22·H24 | ⌥+⇧+I |
| 서식(문단 번호/개요) | 글머리표 속성 삽입/해제 | Ctrl+Shift+Delete | **커맨드는 있으나 단축키 없음** — format:toggle-bullet | H20·H22·H24 | ⌃+⇧+Delete |
| 서식(문단 번호/개요) | 한 수준 증가(문단 번호) | Ctrl+(Num)- | **커맨드는 있으나 단축키 없음** — format:level-increase (shortcutLabel "Ctrl+Num -"만 있고 매핑 없음) | H20·H22·H24 | ⌃+- |
| 서식(문단 번호/개요) | 한 수준 감소(문단 번호) | Ctrl+(Num)+ | **커맨드는 있으나 단축키 없음** — format:level-decrease (shortcutLabel "Ctrl+Num +"만 있고 매핑 없음) | H20·H22·H24 | ⌃++ |
| 서식(문단 번호/개요) | 개요 번호 모양 | Ctrl+K,O | **기능 자체 없음** | H20·H22·H24 | ⌃+K,O |
| 서식(문단 번호/개요) | 개요 속성 삽입/해제 | Ctrl+Insert | **기능 자체 없음** | H20·H22·H24 | ⌃+I |
| 서식(문단 번호/개요) | 한 수준 증가(개요 번호) | Ctrl+(Num)- | **커맨드는 있으나 단축키 없음** — format:level-increase (개요 번호 적용 여부 미확인) | H20·H22·H24 | 미확인 |
| 서식(문단 번호/개요) | 한 수준 감소(개요 번호) | Ctrl+(Num)+ | **커맨드는 있으나 단축키 없음** — format:level-decrease (개요 번호 적용 여부 미확인) | H20·H22·H24 | 미확인 |
| 서식(스타일) | 스타일 적용 [스타일 설정을 완료한 상태] | Ctrl+1,2...0/Ctrl+Alt+1,2...0 | **커맨드는 있으나 단축키 없음** — format:apply-style. 키 충돌: rhwp Ctrl+0 = 100% 보기 | H20·H22·H24 | ⌃+1,2...0 |
| 서식(스타일) | 글자 스타일 해제 [스타일 설정을 완료한 상태] | Ctrl+- | **기능 자체 없음** — 키 충돌: rhwp Ctrl+- = 축소 | H20·H22·H24 | ⌥+- |
| 서식(글자) | 글씨 크게 [글자를 블록으로 선택한 상태] | Alt+Shift+E/Ctrl+] | **그대로 지원** | H20·H22·H24 | ⌘+⇧+E |
| 서식(글자) | 글씨 작게 [글자를 블록으로 선택한 상태] | Alt+Shift+R/Ctrl+[ | **그대로 지원** | H20·H22·H24 | ⌘+⇧+R |
| 서식(글자) | 자간 넓게 [글자를 블록으로 선택한 상태] | Alt+Shift+W | **그대로 지원** | H20·H22·H24 | ⌘+⇧+W |
| 서식(글자) | 자간 좁게 [글자를 블록으로 선택한 상태] | Alt+Shift+N | **그대로 지원** | H20·H22·H24 | ⌘+⇧+N |
| 서식(글자) | 장으로 [글자를 블록으로 선택한 상태] | Alt+Shift+J | **그대로 지원** | H20·H22·H24 | ⌘+⇧+K |
| 서식(글자) | 평으로 [글자를 블록으로 선택한 상태] | Alt+Shift+K | **그대로 지원** | H20·H22·H24 | ⌘+⇧+J |
| 서식(글자) | 밑줄 [글자를 블록으로 선택한 상태] | Alt+Shift+U/Ctrl+U | **그대로 지원** — 부분: Ctrl+U/B/I만. Alt+Shift+U/B/I 미연결 (format:underline/bold/italic) | H20·H22·H24 | ⌘+U |
| 서식(글자) | 진하게 [글자를 블록으로 선택한 상태] | Alt+Shift+B/Ctrl+B | **그대로 지원** — 부분: Ctrl+U/B/I만. Alt+Shift+U/B/I 미연결 (format:underline/bold/italic) | H20·H22·H24 | ⌘+B |
| 서식(글자) | 기울임 [글자를 블록으로 선택한 상태] | Alt+Shift+I/Ctrl+I | **그대로 지원** — 부분: Ctrl+U/B/I만. Alt+Shift+U/B/I 미연결 (format:underline/bold/italic) | H20·H22·H24 | ⌘+I |
| 서식(글자) | 위 첨자 [글자를 블록으로 선택한 상태] | Alt+Shift+P | **커맨드는 있으나 단축키 없음** — format:superscript | H20·H22·H24 | ⌘+⌃+P |
| 서식(글자) | 아래 첨자 [글자를 블록으로 선택한 상태] | Alt+Shift+S | **커맨드는 있으나 단축키 없음** — format:subscript | H20·H22·H24 | ⌘+⌃+S |
| 서식(글자) | 보통 모양 [글자를 블록으로 선택한 상태] | Alt+Shift+C | **OpenHWP 구현(패치 0007)** — ⌥⇧C 진하게·기울임·밑줄·취소선·첨자·외곽선·그림자·양각·음각 해제(글꼴·크기·색 유지) | H20·H22·H24 | ⌘+⌃+C |
| 서식(글자) | 다음 글꼴 [글자를 블록으로 선택한 상태] | Alt+Shift+F | **OpenHWP 구현(패치 0007)** — ⌥⇧F 도구 상자 글꼴 목록의 다음 글꼴 | H20·H22·H24 | ⌘+⌥+F |
| 서식(글자) | 이전 글꼴 [글자를 블록으로 선택한 상태] | Alt+Shift+G | **OpenHWP 구현(패치 0007)** — ⌥⇧G 이전 글꼴 | H20·H22·H24 | ⌘+⌥+G |
| 서식(글자) | 위 첨자/아래 첨자/보통 [글자를 블록으로 선택한 상태] | Ctrl+Alt+A | **OpenHWP 구현(패치 0003)** — format:script-cycle (보통→위→아래→보통) | H20·H22·H24 | ⌘+⌥+A |
| 서식(글자) | 검정 글자색 [글자를 블록으로 선택한 상태] | Ctrl+M,K | **OpenHWP 구현(패치 0003)** — format:text-color-black (블록 없으면 다음 입력 글자에 적용) | H20·H22·H24 | ⌃+M,K |
| 서식(글자) | 빨강 글자 색 [글자를 블록으로 선택한 상태] | Ctrl+M,R | **OpenHWP 구현(패치 0003)** — format:text-color-red (블록 없으면 다음 입력 글자에 적용) | H20·H22·H24 | ⌃+M,R |
| 서식(글자) | 파랑 글자 색 [글자를 블록으로 선택한 상태] | Ctrl+M,B | **OpenHWP 구현(패치 0003)** — format:text-color-blue (블록 없으면 다음 입력 글자에 적용) | H20·H22·H24 | ⌃+M,B |
| 서식(글자) | 자주 글자 색 [글자를 블록으로 선택한 상태] | Ctrl+M,D | **OpenHWP 구현(패치 0003)** — format:text-color-purple (블록 없으면 다음 입력 글자에 적용) | H20·H22·H24 | ⌃+M,D |
| 서식(글자) | 초록 글자 색 [글자를 블록으로 선택한 상태] | Ctrl+M,G | **OpenHWP 구현(패치 0003)** — format:text-color-green (블록 없으면 다음 입력 글자에 적용) | H20·H22·H24 | ⌃+M,G |
| 서식(글자) | 노랑 글자 색 [글자를 블록으로 선택한 상태] | Ctrl+M,Y | **OpenHWP 구현(패치 0003)** — format:text-color-yellow (블록 없으면 다음 입력 글자에 적용) | H20·H22·H24 | ⌃+M,Y |
| 서식(글자) | 청록 글자 색 [글자를 블록으로 선택한 상태] | Ctrl+M,C | **OpenHWP 구현(패치 0003)** — format:text-color-cyan (블록 없으면 다음 입력 글자에 적용) | H20·H22·H24 | ⌃+M,C |
| 서식(글자) | 흰색 글자 색 [글자를 블록으로 선택한 상태] | Ctrl+M,W | **OpenHWP 구현(패치 0003)** — format:text-color-white (블록 없으면 다음 입력 글자에 적용) | H20·H22·H24 | ⌃+M,W |
| 서식(문단) | 빠른 내어쓰기 (두 번째 줄부터 현재 커서 위치에 맞추어 정렬) | Shift+Tab | **그대로 지원** — 본문 Shift+Tab = applyHangingIndentAtCursor | H20·H22·H24 | 미확인 |
| 서식(문단) | 왼쪽 여백 줄이기 | Ctrl+Alt+F5/Ctrl+Shift+E | **OpenHWP 구현(패치 0002)** — format:margin-left-decrease (1pt) | H20·H22·H24 | ⌃+⌥+fn+F5 |
| 서식(문단) | 왼쪽 여백 늘이기 | Ctrl+Alt+F6/Ctrl+Shift+G | **OpenHWP 구현(패치 0002)** — format:margin-left-increase (1pt) | H20·H22·H24 | ⌃+⌥+fn+F6 |
| 서식(문단) | 오른쪽 여백 늘이기 | Ctrl+Alt+F7/Ctrl+Shift+D | **OpenHWP 구현(패치 0002)** — format:margin-right-increase (1pt) | H20·H22·H24 | ⌃+⌥+fn+F7 |
| 서식(문단) | 오른쪽 여백 줄이기 | Ctrl+Alt+F8/Ctrl+Shift+F | **OpenHWP 구현(패치 0002)** — format:margin-right-decrease (1pt) | H20·H22·H24 | ⌃+⌥+fn+F8 |
| 서식(문단) | 첫 줄 내어쓰기 | Ctrl+F5/Ctrl+Shift+O | **OpenHWP 구현(패치 0002)** — format:outdent-first-line (한 글자) | H20·H22·H24 | 미확인 |
| 서식(문단) | 첫 줄 들여 쓰기 | Ctrl+F6/Ctrl+Shift+I | **OpenHWP 구현(패치 0002)** — format:indent-first-line (한 글자) | H20·H22·H24 | ⌃+⌘+fn+F6 |
| 서식(문단) | 양쪽 여백 줄이기 | Ctrl+F7 | **OpenHWP 구현(패치 0002)** — format:margin-both-decrease (1pt) | H20·H22·H24 | ⌃+⌘+fn+F7 |
| 서식(문단) | 양쪽 여백 늘이기 | Ctrl+F8 | **OpenHWP 구현(패치 0002)** — format:margin-both-increase (1pt) | H20·H22·H24 | ⌃+⌘+fn+F8 |
| 서식(문단) | 줄 간격 넓게 | Alt+Shift+Z/Ctrl+Shift+W | **그대로 지원** — 부분: Alt+Shift+Z만. Ctrl+Shift+W 미연결 (format:line-spacing-increase) | H20·H22·H24 | ⌃+⇧+W |
| 서식(문단) | 줄 간격 좁게 | Alt+Shift+A/Ctrl+Shift+Q | **그대로 지원** — 부분: Alt+Shift+A만. Ctrl+Shift+Q 미연결 (format:line-spacing-decrease) | H20·H22·H24 | ⌃+⇧+Q |
| 서식(문단) | 양쪽 정렬 | Ctrl+Shift+M | **그대로 지원** | H20·H22·H24 | ⌃+⇧+M |
| 서식(문단) | 왼쪽 정렬 | Ctrl+Shift+L | **그대로 지원** | H20·H22·H24 | ⌃+⇧+L |
| 서식(문단) | 오른쪽 정렬 | Ctrl+Shift+R | **다른 키로 옮겨짐** — Alt+Shift+H (format:align-right) | H20·H22·H24 | ⌃+⇧+R |
| 서식(문단) | 가운데 정렬 | Ctrl+Shift+C | **다른 키로 옮겨짐** — Alt+Shift+C (format:align-center) | H20·H22·H24 | ⌃+⇧+C |
| 서식(문단) | 배분 정렬 | Ctrl+Shift+T | **다른 키로 옮겨짐** — Alt+Shift+D (format:align-distribute) | H20·H22·H24 | ⌃+⇧+T |
| 쪽 | 편집 용지 | F7 | **그대로 지원** — file:page-setup | H20·H22·H24 | fn+F7 |
| 쪽 | 머리말/꼬리말 | Ctrl+N,H | **커맨드는 있으나 단축키 없음** — page:header-create / page:footer-create | H20·H22·H24 | ⌃+N,H |
| 쪽 | 쪽 번호 매기기 | Ctrl+N,P | **기능 자체 없음** — 유사: page:new-page-num, page:insert-field-pagenum | H20·H22·H24 | ⌃+N,P |
| 쪽 | 감추기 | Ctrl+N,S | **다른 키로 옮겨짐** — Ctrl+M,S (page:hide) | H20·H22·H24 | ⌃+N,S |
| 쪽 | 구역 설정 | Ctrl+N,G | **커맨드는 있으나 단축키 없음** — page:section-settings | H20·H22·H24 | 미확인 |
| 쪽 | 쪽 나누기 | Ctrl+Enter/Ctrl+J | **그대로 지원** — 부분: Ctrl+Enter만. Ctrl+J 없음 (page:break) | H20·H22·H24 | ⌃+Return |
| 쪽 | 단 나누기 | Ctrl+Shift+Enter | **그대로 지원** | H20·H22·H24 | ⌃+⇧+Return |
| 쪽 | 단 설정 나누기 | Ctrl+Alt+Enter | **그대로 지원** | H20·H22·H24 | 미확인 |
| 쪽 | 구역 나누기 | Alt+Shift+Enter | **OpenHWP 구현(패치 0003)** — page:section-break (본문에서만, 코어 splitSection) | H20·H22·H24 | ⌥+⇧+Return |
| 쪽 | 강제 줄 나누기 | Shift+Enter | **그대로 지원** | H20·H22·H24 | ⇧+Return |
| 도구 | 맞춤법 | F8 | **기능 자체 없음** | H20·H22·H24 | fn+F8 |
| 도구 | 한컴 사전 | Shift+F6/F12 | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 한자 사전 | Shift+F9 | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 유의어/반의어 사전 | Ctrl+F12 | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 빠른 교정 내용 | Shift+F8 | **기능 자체 없음** | H20·H22·H24 | ⇧+fn+F8 |
| 도구 | 글자판 바꾸기 | Alt+F2 | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 글자판 보기 | Alt+F1 | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 한/영 자판 전환 (1, 2 글자판) | 왼쪽 Shift+SpaceBar | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 3, 4 글자판 전환 | 오른쪽 Shift+SpaceBar | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 스크립트 매크로 정의 | Alt+Shift+H | **기능 자체 없음** — 키 충돌: rhwp Alt+Shift+H = 오른쪽 정렬 | H20·H22·H24 | 미확인 |
| 도구 | 스크립트 매크로 중지 | Alt+Shift+X | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 매크로 실행 | Alt+Shift+L | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 매크로1 | Alt+Shift+1~10, - | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 매크로2 | Alt+1~10, - | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 차례 새로 고침 | Ctrl+K,U | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 모든 차례 새로 고침 | Ctrl+K,A | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 제목 차례 표시 | Ctrl+K,T | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 차례 숨기기 | Ctrl+K,S | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 색인 표시 달기 | Ctrl+K,I | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 메일 머지 필드 넣기 | Ctrl+K,M | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 메일 머지 만들기 | Alt+M | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 도구 | 프레젠테이션 실행 | Ctrl+K,P | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 표 | 표 만들기 | Ctrl+N,T | **OpenHWP 구현(패치 0005)** — Ctrl+N,T 가 그리드 피커 대신 '표 만들기' 창을 바로 연다 (Enter 로 생성) | H20·H22·H24 | ⌃+N,T |
| 표 | 첫째 셀 선택 [표를 선택한 상태] | F5 | **미확인** — 미확인: F5 처리가 표 개체 선택 분기보다 앞에 있어 동작이 커서 위치에 좌우됨 | H20·H22·H24 | fn+F5 |
| 표 | 표 뒤집기 [표를 선택한 상태] | T | **기능 자체 없음** — 유사 기능만: table:transpose-copy/paste | H20·H22·H24 | T |
| 표 | 개체 속성 [표를 선택한 상태] | P | **OpenHWP 구현(패치 0005)** — 표/셀 속성 창 | H20·H22·H24 | P |
| 표 | 오려 두기 [표를 선택한 상태] | Ctrl+X/Shift+Delete | **그대로 지원** — 부분: Ctrl 조합만 | H20·H22·H24 | ⌘+X |
| 표 | 복사하기 [표를 선택한 상태] | Ctrl+C/Ctrl+Insert | **그대로 지원** — 부분: Ctrl 조합만 | H20·H22·H24 | ⌘+C |
| 표 | 지우기 [표를 선택한 상태] | Ctrl+E | **OpenHWP 구현(패치 0005)** — 표 지우기 | H20·H22·H24 | ⌘+E |
| 표 | 맨 앞으로 [표를 선택한 상태] | Shift+Page Up | **OpenHWP 구현(패치 0005)** — setControlZOrderAt front | H20·H22·H24 | ⇧+Page Up |
| 표 | 맨 뒤로 [표를 선택한 상태] | Shift+Page Down | **OpenHWP 구현(패치 0005)** — setControlZOrderAt back | H20·H22·H24 | ⇧+Page Down |
| 표 | 글 앞으로 [표를 선택한 상태] | Shift+Home | **OpenHWP 구현(패치 0005)** — setControlZOrderAt inFrontOfText | H20·H22·H24 | ⇧+Home |
| 표 | 글 뒤로 [표를 선택한 상태] | Shift+End | **OpenHWP 구현(패치 0005)** — setControlZOrderAt behindText | H20·H22·H24 | ⇧+End |
| 표 | 캡션 넣기 [표를 선택한 상태] | Ctrl+N,C | **커맨드는 있으나 단축키 없음** — table:caption-toggle | H20·H22·H24 | ⌃+N,C |
| 표 | 테두리 속성 [표를 선택한 상태] | L | **OpenHWP 구현(패치 0005)** — 표/셀 속성 창의 테두리 탭 | H20·H22·H24 | 미확인 |
| 표 | 배경 속성 [표를 선택한 상태] | C | **OpenHWP 구현(패치 0005)** — 표/셀 속성 창의 배경 탭 | H20·H22·H24 | C |
| 표 | 현재 셀 선택(방향키 누르면 셀 블록 이동) [표 내부에 커서를 둔 상태] | F5 | **그대로 지원** | H20·H22·H24 | fn+F5 |
| 표 | 현재 셀 선택(방향키 누르면 셀 블록 확장) [표 내부에 커서를 둔 상태] | Shift+F5 | **OpenHWP 구현(패치 0005)** — 셀 블록을 확장 단계로 바로 시작 | H20·H22·H24 | ⇧+F5 |
| 표 | 셀 단위로 커서 이동 [표 내부에 커서를 둔 상태] | Alt+방향키 | **OpenHWP 구현(패치 0005)** — 병합 셀을 고려해 이웃 셀로 이동 | H20·H22·H24 | ⌥+방향 키 |
| 표 | 줄 추가하기 [표 내부에 커서를 둔 상태] | Ctrl+Enter | **OpenHWP 구현(패치 0003)** — 표 안에서만 table:insert-row-below, 표 밖은 쪽 나누기 그대로 | H20·H22·H24 | ⌃+Return |
| 표 | 줄 지우기 [표 내부에 커서를 둔 상태] | Ctrl+BackSpace | **OpenHWP 구현(패치 0003)** — 표 안에서만 table:delete-row, 표 밖은 단어 지우기 그대로 | H20·H22·H24 | ⌃+Delete |
| 표 | 표 안에서 다른 셀로 이동(정방향) [표 내부에 커서를 둔 상태] | Tab | **그대로 지원** — 마지막 셀 Tab = 줄 자동 추가 | H20·H22·H24 | Tab |
| 표 | 표 안에서 다른 셀로 이동(역방향) [표 내부에 커서를 둔 상태] | Shift+Tab | **그대로 지원** — 마지막 셀 Tab = 줄 자동 추가 | H20·H22·H24 | ⇧+Tab |
| 표 | 표 안에 탭 삽입 [표 내부에 커서를 둔 상태] | Ctrl+Tab | **OpenHWP 구현(패치 0005)** — 셀 안에 탭 문자 | H20·H22·H24 | 미확인 |
| 표 | 빠른 내어쓰기 (두 번째 줄부터 현재 커서 위치에 맞추어 정렬) [표 내부에 커서를 둔 상태] | Ctrl+Shift+Tab | **기능 자체 없음** — Shift+Tab은 이전 셀 이동만 | H20·H22·H24 | 미확인 |
| 표 | 표 안에 표 만들기 [표 내부에 커서를 둔 상태] | Ctrl+N,T | **OpenHWP 구현(패치 0005)** — '표 만들기' 창을 바로 연다 | H20·H22·H24 | 미확인 |
| 표 | 표 나누기 [표 내부에 커서를 둔 상태] | Ctrl+N,A | **다른 키로 옮겨짐** — Ctrl+M,A (table:split) | H20·H22·H24 | ⌃+N,A |
| 표 | 표 붙이기 [표 내부에 커서를 둔 상태] | Ctrl+N,Z | **다른 키로 옮겨짐** — Ctrl+M,Z (table:attach) | H20·H22·H24 | ⌃+N,Z |
| 표 | 붙이기 [표 내부에 커서를 둔 상태] | Ctrl+V | **그대로 지원** | H20·H22·H24 | ⌘+V |
| 표 | 문자표 [표 내부에 커서를 둔 상태] | Ctrl+F10 | **다른 키로 옮겨짐** — Alt+F10 (insert:symbols) | H20·H22·H24 | ⌘+fn+F10 |
| 표 | 인쇄 [표 내부에 커서를 둔 상태] | Alt+P | **커맨드는 있으나 단축키 없음** — file:print (Alt+P 미연결, Ctrl+P는 동작) | H20·H22·H24 | ⌘+P |
| 표 | 글자 모양 [표 내부에 커서를 둔 상태] | Alt+L | **그대로 지원** | H20·H22·H24 | ⌘+L |
| 표 | 문단 모양 [표 내부에 커서를 둔 상태] | Alt+T | **그대로 지원** | H20·H22·H24 | ⌘+T |
| 표 | 스타일 [표 내부에 커서를 둔 상태] | F6 | **그대로 지원** | H20·H22·H24 | fn+F6 |
| 표 | 문단 번호 모양 [표 내부에 커서를 둔 상태] | Ctrl+K,N | **그대로 지원** | H20·H22·H24 | ⌃+K,N |
| 표 | 줄/칸 추가하기 [표 내부에 커서를 둔 상태] | Alt+Insert | **OpenHWP 구현(패치 0005)** — table:insert-row-col (Alt+Enter 도 그대로) | H20·H22·H24 | ⌃+I |
| 표 | 줄/칸 지우기 [표 내부에 커서를 둔 상태] | Alt+Delete | **그대로 지원** — table:delete-row-col | H20·H22·H24 | ⌃+Delete |
| 표 | 가로 합계 [표 내부에 커서를 둔 상태] | Ctrl+Shift+H | **OpenHWP 구현(패치 0005)** — 표 안에서만 =SUM(LEFT) 결과를 현재 셀에 (표 밖 Ctrl+Shift+H 는 문서 이력 그대로) | H20·H22·H24 | ⌃+⇧+H |
| 표 | 세로 합계 [표 내부에 커서를 둔 상태] | Ctrl+Shift+V | **OpenHWP 구현(패치 0005)** — =SUM(ABOVE) | H20·H22·H24 | ⌃+⇧+V |
| 표 | 가로 평균 [표 내부에 커서를 둔 상태] | Ctrl+Shift+J | **OpenHWP 구현(패치 0005)** — =AVERAGE(LEFT) | H20·H22·H24 | ⌃+⇧+J |
| 표 | 세로 평균 [표 내부에 커서를 둔 상태] | Ctrl+Shift+B | **OpenHWP 구현(패치 0005)** — =AVERAGE(ABOVE) | H20·H22·H24 | ⌃+⇧+B |
| 표 | 가로 곱 [표 내부에 커서를 둔 상태] | Ctrl+Shift+K | **OpenHWP 구현(패치 0005)** — =PRODUCT(LEFT) | H20·H22·H24 | ⌃+⇧+K |
| 표 | 세로 곱 [표 내부에 커서를 둔 상태] | Ctrl+Shift+N | **OpenHWP 구현(패치 0005)** — =PRODUCT(ABOVE) | H20·H22·H24 | ⌃+⇧+N |
| 표 | 계산식 [표 내부에 커서를 둔 상태] | Ctrl+N,F | **커맨드는 있으나 단축키 없음** — table:formula — shortcutLabel Ctrl+M,F지만 chordMapM에 f 없음(IME 경로 codeToKey만 KeyF 보유) → 실제 미동작 | H20·H22·H24 | ⌃+N,F |
| 표 | 셀 확장 모드 [셀 블록 상태 <F5>] | F3 또는 F5 | **그대로 지원** — 부분: F5 반복=단계 전환. F3은 본문 블록 모드로 빠짐 | H20·H22·H24 | fn+F3 또는 fn+F5 |
| 표 | 칸 전체 블록 [셀 블록 상태 <F5>] | F7 | **OpenHWP 구현(패치 0005)** — 현재 칸 전체 선택 | H20·H22·H24 | fn+F7 |
| 표 | 줄 전체 블록 [셀 블록 상태 <F5>] | F8 | **OpenHWP 구현(패치 0005)** — 현재 줄 전체 선택 | H20·H22·H24 | fn+F8 |
| 표 | 현재 셀의 크기 조절 [셀 블록 상태 <F5>] | Shift+화살표 | **OpenHWP 구현(패치 0005)** — 그 셀 경계만 움직이고 같은 줄 이웃이 받음(다른 줄·칸 그대로). 맥에서는 ⌥+화살표도 같은 동작(사용자 지정) | H20·H22·H24 | ⇧+화살표 |
| 표 | 현재 셀이 속한 가로줄/세로 칸 전체 크기 [셀 블록 상태 <F5>] | Ctrl+화살표 | **그대로 지원** — ⌘/Ctrl+화살표 = 칸·줄 전체 크기. 이어 누르면 되돌리기 1개로 합침(패치 0005) | H20·H22·H24 | ⌃+⌥+화살표 |
| 표 | 표 크기를 고정한 채 가로줄/세로 칸 크기 [셀 블록 상태 <F5>] | Alt+화살표 | **사용자 지정(패치 0016)** — 맥 OpenHWP 에서 ⌥+화살표는 「고른 셀만」(한컴 Shift+화살표 동작). 이 동작(칸·줄 전체, 이웃이 받음)은 ⌥⇧+화살표 | H20·H22·H24 | ⌥+화살표 |
| 표 | 편집 모드로 전환 [셀 블록 상태 <F5>] | Enter | **OpenHWP 구현(패치 0005)** — 셀 블록을 풀고 그 셀에서 편집 | H20·H22·H24 | Return |
| 표 | 표 안에서 다른 셀로 이동(정방향) [셀 블록 상태 <F5>] | Tab | **그대로 지원** — 셀 블록 해제 후 셀 이동 | H20·H22·H24 | Tab |
| 표 | 표 안에서 다른 셀로 이동(역방향) [셀 블록 상태 <F5>] | Shift+Tab | **그대로 지원** — 셀 블록 해제 후 셀 이동 | H20·H22·H24 | ⇧+Tab |
| 표 | 줄 추가하기 [셀 블록 상태 <F5>] | Ctrl+Enter | **OpenHWP 구현(패치 0003)** — table:insert-row-below (셀 블록은 풀리고 커서 셀 기준) | H20·H22·H24 | ⌃+Return |
| 표 | 줄 지우기 [셀 블록 상태 <F5>] | Ctrl+BackSpace | **OpenHWP 구현(패치 0003)** — table:delete-row (셀 블록은 풀리고 커서 셀 기준) | H20·H22·H24 | ⌃+Delete |
| 표 | 표 빠져나가기 [셀 블록 상태 <F5>] | Shift+Esc | **OpenHWP 구현(패치 0005)** — 표 바로 뒤로 커서 이동 (셀 안 커서에서도 동작) | H20·H22·H24 | ⇧+Esc |
| 표 | 표 안에 표 만들기 [셀 블록 상태 <F5>] | Ctrl+N,T | **OpenHWP 구현(패치 0005)** — '표 만들기' 창을 바로 연다 | H20·H22·H24 | 미확인 |
| 표 | 줄/칸 추가하기 [셀 블록 상태 <F5>] | Alt+Insert | **다른 키로 옮겨짐** — Alt+Enter (table:insert-row-col) | H20·H22·H24 | ⌃+I |
| 표 | 줄/칸 지우기 [셀 블록 상태 <F5>] | Alt+Delete | **그대로 지원** — 셀 블록 해제 후 실행 | H20·H22·H24 | ⌃+Delete |
| 표 | 오려 두기 [셀 블록 상태 <F5>] | Ctrl+X | **미확인** — 미확인: 셀 블록 상태의 클립보드 처리 미검증 | H20·H22·H24 | ⌘+X |
| 표 | 복사하기 [셀 블록 상태 <F5>] | Ctrl+C | **미확인** — 미확인: 셀 블록 상태의 클립보드 처리 미검증 | H20·H22·H24 | ⌘+C |
| 표 | 셀 지우기 [셀 블록 상태 <F5>] | Ctrl+E | **그대로 지원** — 셀 블록 유지한 채 내용 지우기 | H20·H22·H24 | ⌘+E |
| 표 | 글자 모양 [셀 블록 상태 <F5>] | Alt+L | **그대로 지원** — 부분: 셀 블록을 먼저 해제하고 현재 셀 기준으로 실행 | H20·H22·H24 | ⌘+L |
| 표 | 문단 모양 [셀 블록 상태 <F5>] | Alt+T | **그대로 지원** — 부분: 셀 블록을 먼저 해제하고 현재 셀 기준으로 실행 | H20·H22·H24 | ⌘+T |
| 표 | 스타일 [셀 블록 상태 <F5>] | F6 | **그대로 지원** — 부분: 셀 블록을 먼저 해제하고 현재 셀 기준으로 실행 | H20·H22·H24 | fn+F6 |
| 표 | 표/셀 속성 [셀 블록 상태 <F5>] | P | **OpenHWP 구현(패치 0005)** — table:cell-props | H20·H22·H24 | P |
| 표 | 각 셀 테두리 모양 [셀 블록 상태 <F5>] | L | **OpenHWP 구현(패치 0005)** — table:border-each | H20·H22·H24 | L |
| 표 | 각 셀 배경 모양 [셀 블록 상태 <F5>] | C | **OpenHWP 구현(패치 0005)** — table:border-each 배경 탭 | H20·H22·H24 | C |
| 표 | 여러 셀 테두리 모양 [셀 블록 상태 <F5>] | B | **OpenHWP 구현(패치 0005)** — table:border-one | H20·H22·H24 | B |
| 표 | 여러 셀 배경 모양 [셀 블록 상태 <F5>] | F | **OpenHWP 구현(패치 0005)** — table:border-one 배경 탭 | H20·H22·H24 | F |
| 표 | 셀 내용 지우기 [셀 블록 상태 <F5>] | Ctrl+E 또는 Delete | **그대로 지원** — 셀 블록 유지한 채 내용 지우기 | H20·H22·H24 | ⌃+E 또는 Delete |
| 표 | 줄 높이를 같게 [셀 블록 상태 <F5>] | H | **OpenHWP 구현(패치 0005)** — equalizeTableCellSizes height | H20·H22·H24 | H |
| 표 | 줄 너비를 같게 [셀 블록 상태 <F5>] | W | **OpenHWP 구현(패치 0005)** — equalizeTableCellSizes width | H20·H22·H24 | W |
| 표 | 셀 합치기 [셀 블록 상태 <F5>] | M | **그대로 지원** — resolveCellBlockLetterShortcut | H20·H22·H24 | M |
| 표 | 셀 나누기 [셀 블록 상태 <F5>] | S | **그대로 지원** — resolveCellBlockLetterShortcut | H20·H22·H24 | S |
| 표 | 블록 합계 [셀 블록 상태 <F5>] | Ctrl+Shift+S | **그대로 지원** — table:block-sum/avg/product | H20·H22·H24 | ⌃+⇧+S |
| 표 | 블록 평균 [셀 블록 상태 <F5>] | Ctrl+Shift+A | **그대로 지원** — table:block-sum/avg/product | H20·H22·H24 | ⌃+⇧+A |
| 표 | 블록 곱 [셀 블록 상태 <F5>] | Ctrl+Shift+P | **그대로 지원** — table:block-sum/avg/product | H20·H22·H24 | ⌃+⇧+P |
| 도구 | 도움말 | F1 | **기능 자체 없음** | H20·H22·H24 | ⌘+⇧+? |
| 보기 | 메뉴 | F10/Alt | **기능 자체 없음** | H20·H22·H24 | ⌃+fn+F2 |
| 편집 | 빠른 메뉴 | Shift+F10 | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 고정폭 빈칸 | Alt+SpaceBar | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 묶음 빈칸 | Ctrl+Alt+SpaceBar | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 입력 | 무른 하이픈(-) | Ctrl+Shift+- | **기능 자체 없음** | H20·H22·H24 | 미확인 |
| 개체 | 개체 선택 | F11 | **그대로 지원** — handleF11 (Shift+F11 = 순방향) | H20·H22·H24 | 미확인 |
| 보기 | 도구 상자 단계별 접기/펴기 | Ctrl+F1 | **그대로 지원** — view:toolbox-basic | H20·H22·H24 | 미확인 |
| 입력 | 인명 한자로 바꾸기 | Ctrl+Alt+F10 | **기능 자체 없음** | H20·H22 (H24 목록에서 제외) | 미확인 |

## 요약

- 총 **335개** (H24 334 + H20·H22 전용 1, 작업 상태별로 같은 기능이 여러 번 나오는 것 포함)
- 그대로 지원: **107**
- 다른 키로 옮겨짐: **20**
- 커맨드는 있으나 단축키 없음: **41**
- 기능 자체 없음: **163**
- 미확인: **4**

### 단축키만 연결하면 되는 것 (커맨드 이미 있음)

- [편집] 찾기 — `Ctrl+Q,F` → edit:find — Ctrl+Q,F 미연결(Ctrl+F로 열림)
- [편집] 고치기 — `Ctrl+N,K` → field:edit (누름틀 고치기만). shortcutLabel은 Ctrl+M,K지만 chordMapM에 k 없음 → 실제 미동작
- [입력] 미주 — `Ctrl+N,E` → insert:endnote
- [입력] 그림 — `Ctrl+N,I` → insert:image
- [입력] 글상자 — `Ctrl+N,B` → insert:textbox
- [입력] 캡션 넣기 — `Ctrl+N,C` → insert:caption-toggle
- [입력] 필드 입력 — `Ctrl+K,E` → insert:field — shortcutLabel Ctrl+K+E지만 chordMapK에 e 없음 → 실제 미동작
- [개체] 맨 앞으로 [개체를 선택한 상태(공통 단축키)] — `Shift+Page Up` → insert:arrange-front (Shift+PgUp은 화면 스크롤로 먼저 소비)
- [개체] 맨 뒤로 [개체를 선택한 상태(공통 단축키)] — `Shift+Page Down` → insert:arrange-back (Shift+PgDn은 화면 스크롤로 먼저 소비)
- [개체] 개체 묶기 [개체를 선택한 상태(공통 단축키)] — `G` → insert:group-shapes
- [개체] 개체 풀기 [개체를 선택한 상태(공통 단축키)] — `U` → insert:ungroup-shapes
- [개체] 캡션 넣기 [개체를 선택한 상태(공통 단축키)] — `Ctrl+N,C` → insert:caption-toggle
- [개체] 선 속성 [개체를 선택한 상태(공통 단축키)] — `L` → format:object-properties (선 탭 바로 열기 없음)
- [개체] 배경 [그리기, 글상자를 선택한 상태] — `C` → format:object-properties (채우기 탭 바로 열기 없음)
- [서식(문단 번호/개요)] 문단 번호 속성 삽입/해제 — `Ctrl+Shift+Insert` → format:toggle-numbering
- [서식(문단 번호/개요)] 글머리표 속성 삽입/해제 — `Ctrl+Shift+Delete` → format:toggle-bullet
- [서식(문단 번호/개요)] 한 수준 증가(문단 번호) — `Ctrl+(Num)-` → format:level-increase (shortcutLabel "Ctrl+Num -"만 있고 매핑 없음)
- [서식(문단 번호/개요)] 한 수준 감소(문단 번호) — `Ctrl+(Num)+` → format:level-decrease (shortcutLabel "Ctrl+Num +"만 있고 매핑 없음)
- [서식(문단 번호/개요)] 한 수준 증가(개요 번호) — `Ctrl+(Num)-` → format:level-increase (개요 번호 적용 여부 미확인)
- [서식(문단 번호/개요)] 한 수준 감소(개요 번호) — `Ctrl+(Num)+` → format:level-decrease (개요 번호 적용 여부 미확인)
- [서식(스타일)] 스타일 적용 [스타일 설정을 완료한 상태] — `Ctrl+1,2...0/Ctrl+Alt+1,2...0` → format:apply-style. 키 충돌: rhwp Ctrl+0 = 100% 보기
- [서식(글자)] 위 첨자 [글자를 블록으로 선택한 상태] — `Alt+Shift+P` → format:superscript
- [서식(글자)] 아래 첨자 [글자를 블록으로 선택한 상태] — `Alt+Shift+S` → format:subscript
- [쪽] 머리말/꼬리말 — `Ctrl+N,H` → page:header-create / page:footer-create
- [쪽] 구역 설정 — `Ctrl+N,G` → page:section-settings
- [표] 표 만들기 — `Ctrl+N,T` → table:create
- [표] 개체 속성 [표를 선택한 상태] — `P` → format:object-properties (표 선택 키 분기가 P를 처리하지 않고 선택부터 해제)
- [표] 캡션 넣기 [표를 선택한 상태] — `Ctrl+N,C` → table:caption-toggle
- [표] 테두리 속성 [표를 선택한 상태] — `L` → format:object-properties (탭 바로 열기 없음)
- [표] 배경 속성 [표를 선택한 상태] — `C` → format:object-properties (탭 바로 열기 없음)
- [표] 표 안에 표 만들기 [표 내부에 커서를 둔 상태] — `Ctrl+N,T` → table:create
- [표] 인쇄 [표 내부에 커서를 둔 상태] — `Alt+P` → file:print (Alt+P 미연결, Ctrl+P는 동작)
- [표] 계산식 [표 내부에 커서를 둔 상태] — `Ctrl+N,F` → table:formula — shortcutLabel Ctrl+M,F지만 chordMapM에 f 없음(IME 경로 codeToKey만 KeyF 보유) → 실제 미동작
- [표] 표 안에 표 만들기 [셀 블록 상태 <F5>] — `Ctrl+N,T` → table:create
- [표] 표/셀 속성 [셀 블록 상태 <F5>] — `P` → table:cell-props (P 키는 셀 블록 해제 후 글자 입력으로 흘러감)
- [표] 각 셀 테두리 모양 [셀 블록 상태 <F5>] — `L` → table:border-each
- [표] 각 셀 배경 모양 [셀 블록 상태 <F5>] — `C` → table:border-each
- [표] 여러 셀 테두리 모양 [셀 블록 상태 <F5>] — `B` → table:border-one
- [표] 여러 셀 배경 모양 [셀 블록 상태 <F5>] — `F` → table:border-one
- [표] 줄 높이를 같게 [셀 블록 상태 <F5>] — `H` → table:cell-height-equal (shortcutLabel H, execute 비어 있음, 키 매핑 없음)
- [표] 줄 너비를 같게 [셀 블록 상태 <F5>] — `W` → table:cell-width-equal (shortcutLabel W, execute 비어 있음, 키 매핑 없음)

**보조 키만 추가하면 되는 것** (주 키는 이미 동작, 커맨드 있음)

- `Alt+S` → file:save
- `Alt+P` → file:print
- `Ctrl+H`, `Ctrl+Q,A` → edit:find-replace
- `Ctrl+Q,F` → edit:find
- `Alt+Shift+U/B/I` → format:underline / format:bold / format:italic
- `Ctrl+Shift+W` / `Ctrl+Shift+Q` → format:line-spacing-increase / -decrease
- `Ctrl+J` → page:break
- `Alt+Insert` → table:insert-row-col (지금은 Alt+Enter만)

**라벨만 있고 실제로는 안 눌리는 키** (shortcutLabel ≠ 실제 매핑, 우선 손볼 곳)

- field:edit — 라벨 `Ctrl+M,K`, chordMapM에 k 없음
- insert:field — 라벨 `Ctrl+K+E`, chordMapK에 e 없음
- table:formula — 라벨 `Ctrl+M,F`, chordMapM에 f 없음(IME 경로 codeToKey에만 KeyF)
- format:level-increase / -decrease — 라벨 `Ctrl+Num -/+`, 매핑 없음
- table:cell-height-equal / cell-width-equal — 라벨 `H`/`W`, 매핑 없음 + execute() 비어 있음(기능 구현 필요)
- format:object-properties — 표 개체 선택 분기가 `P`를 처리하지 않고 선택부터 해제(그림·도형 선택에선 동작)

### 되돌릴 옮겨진 키 (네이티브 맥 앱이면 원래 한컴 키로 복원 가능)

| 기능 | 한컴 원래 키 | rhwp 현재 키 | 옮긴 이유(코드 주석) | 비고 |
|---|---|---|---|---|
| 각주 / 수식 / 감추기 / 표 나누기 / 표 붙이기 | Ctrl+N,N / N,M / N,S / N,A / N,Z | Ctrl+M,N / M,M / M,S / M,A / M,Z | Chrome이 Ctrl+N(새 창)을 막을 수 없음 | 복원하면 Ctrl+N chord에 표 만들기(T)·미주(E)·그림(I)·글상자(B)·캡션(C)·머리말(H)·구역(G)·계산식(F)·고치기(K)도 함께 붙이기 좋음. Ctrl+M은 한컴 글자색 chord(K/R/B/D/G/Y/C/W)로 비게 됨 |
| 오른쪽 / 가운데 / 배분 정렬 | Ctrl+Shift+R / C / T | Alt+Shift+H / C / D | 강제 새로고침·요소 검사·탭 복원 충돌 | 복원하면 Alt+Shift+H(한컴: 스크립트 매크로 정의), Alt+Shift+C(한컴: 보통 모양)가 비게 됨 |
| 문자표 | Ctrl+F10 | Alt+F10 | 주석 없음 | 한컴에서 Shift+Alt+F10은 확장 한자-B 입력 |
| 다른 이름으로 저장 | Alt+V | Ctrl+Shift+S | 주석 없음(Task #833) | Alt+V를 쓰려면 rhwp의 Alt+V,T(투명 선) chord 정리 필요. Ctrl+Shift+S는 셀 블록에서 블록 합계와 문맥 공유 |
| 불러오기 | Alt+O | Ctrl+O | 주석 없음 | 한컴 Ctrl+O = 문서 끼워 넣기. 한컴 Mac판은 ⌘+O = 불러오기 |
| 화면 확대/축소 | Shift+(Num)+/- | Ctrl+= / Ctrl+- / Ctrl+0 | 브라우저 관례 | H24 Ctrl+= 는 "이전 커서 위치로 이동"과 충돌 |
| 문서 처음/끝으로 | Ctrl+PgUp / Ctrl+PgDn | Ctrl+Home / Ctrl+End | 주석 없음 | 한컴 Ctrl+Home/End는 화면 첫/끝 줄 |
| 줄/칸 추가하기 | Alt+Insert | Alt+Enter | 주석 없음(맥 키보드에 Insert 없음) | Alt+Enter 유지 + Alt+Insert 추가 권장 |
| 수식 넣기(수식 편집기) | Shift+Esc | Ctrl+Enter | 주석 없음 | Esc는 취소 |
| 한 단어 왼/오른쪽 | Ctrl+←/→ | 맥 플랫폼: ⌥+←/→ | macOS 관례(navigation-keymap.ts) | 한컴 Mac판도 ⌥+←/→ — 되돌리지 말 것 |

## 맥 고려 메모

1. **Option = Alt**: rhwp는 `altKey`로 매칭하고, 맥에서 Option+문자가 특수문자(예: Option+G → ©)로 바뀌는 문제를 물리 키 `code`(KeyG 등)로 보정해 둔 키가 있다(Alt+C, Alt+G, Alt+Shift+J/K/N/W). 나머지 Alt 키(Alt+L, Alt+T, Alt+N, Alt+Shift+E/R/A/Z/H/C/D 등)는 `key`만 보거나 한글 자모만 추가돼 있어, 영문 자판에서 Option 조합 특수문자로 바뀌면 안 눌릴 수 있다(코드상 code 보정 없음 — 실기 확인 필요).
2. **F1~F12는 fn 필요**: Apple 키보드 맨 윗줄은 기본이 밝기·Mission Control·음량 등 특수 기능이고, 표준 기능 키로 쓰려면 fn(지구본)을 함께 눌러야 한다(APPLE). 한컴 Mac판도 `fn+F7`, `fn+F3`처럼 표기(HMAC). 영향 키: F3(블록), F5(셀 블록), F6(스타일), F7(편집 용지), F8(맞춤법), F9(한자), F11(개체 선택), Shift+F10, Ctrl+F2 등.
3. **rhwp는 Ctrl과 ⌘를 같은 키로 본다.** 한컴 Mac판은 한 번 누르는 명령은 ⌘(⌘+S, ⌘+Z…), 연속 키는 ⌃(⌃+N,T / ⌃+G,P / ⌃+Q,I)로 나눈다(HMAC). 네이티브 앱에서 ⌘로 받으면 아래 시스템·메뉴 키와 겹친다.

### macOS 시스템/앱 기본 키와 겹치는 한컴 키

| 한컴 키(기능) | 맥에서 눌리는 키 | macOS 기본 동작 | 근거 |
|---|---|---|---|
| Ctrl+Alt+SpaceBar (묶음 빈칸) | ⌃⌥Space | 다음/이전 입력 소스 선택 | APPLE |
| (참고) 입력기 전환 | ⌃Space | 이전/다음 입력 소스 선택 — 한컴 목록엔 Ctrl+Space 단독 키 없음. 한/영 전환은 한컴에서 왼쪽 Shift+Space | APPLE |
| Ctrl+Alt+SpaceBar를 ⌘로 받을 때 | ⌘⌥Space | Finder 윈도우에서 Spotlight 검색 | APPLE |
| Ctrl+↑ (한 문단 위로) | ⌃↑ | Mission Control 열기 | APPLE |
| Ctrl+↓ (한 문단 아래로) | ⌃↓ | 전면 앱 윈도우 모두 표시 | APPLE |
| Ctrl+←/→ (한 단어 이동) | ⌃←/→ | Mission Control 데스크톱(Space) 전환 | 사용자 제시 · APPLE 본 문서에선 미확인 |
| F11 (개체 선택) | fn+F11 | 데스크탑 표시 | APPLE |
| Ctrl+F2 (찾아 바꾸기) | ⌃F2 | 초점을 메뉴 막대로 이동 | APPLE |
| Ctrl+F3 (상용구 내용 보기) | ⌃F3 | 초점을 Dock으로 이동 | APPLE |
| Ctrl+F4 (문서 닫기) | ⌃F4 | 활성/다음 윈도우로 초점 이동 | APPLE |
| Ctrl+F5 / Ctrl+Alt+F5 (첫 줄 내어쓰기 / 왼쪽 여백 줄이기) | ⌃F5 | 윈도우 도구 막대로 초점 이동 | APPLE |
| Ctrl+F6 / Ctrl+Alt+F6 (첫 줄 들여 쓰기 / 왼쪽 여백 늘이기) | ⌃F6 | 플로팅 윈도우로 초점 이동 | APPLE |
| Ctrl+F7 / Ctrl+Alt+F7 (양쪽 여백 줄이기 / 오른쪽 여백 늘이기) | ⌃F7 | Tab 초점 이동 방식 변경 | APPLE |
| Ctrl+F8 / Ctrl+Alt+F8 (양쪽 여백 늘이기 / 오른쪽 여백 줄이기) | ⌃F8 | 메뉴 막대 상태 메뉴로 초점 이동 | APPLE |
| Ctrl+F5 계열을 ⌘로 받을 때 | ⌘F5 계열 | 손쉬운 사용 단축키 패널 | APPLE |
| Ctrl+Tab (문서 탭 순환 / 표 안 탭 삽입) | ⌃Tab | 텍스트 필드 선택 시 다음 제어기로 이동(키보드 초점) | APPLE |
| Alt+Tab (창 전환) | ⌥Tab / ⌘Tab | 앱 전환은 ⌘Tab | APPLE |
| Ctrl+H (찾아 바꾸기) | ⌘H | 앱 가리기 | APPLE |
| Ctrl+Q,? 연속 키 (찾기 Q,F·바꾸기 Q,A·거꾸로 찾기 Q,L·문서 정보 Q,I/D·책갈피 이동 Q,1~0·하이퍼링크 Q,B/R) | ⌘Q | 앱 종료 | APPLE |
| Ctrl+Shift+Q (줄 간격 좁게) | ⌘⇧Q | 로그아웃(확인 창) | APPLE |
| Ctrl+W,M / Ctrl+W,N (모두 아이콘 / 화면 이동) | ⌘W | 윈도우 닫기 | APPLE |
| Ctrl+M,? (한컴 글자색 · rhwp의 Ctrl+N 대체 chord) | ⌘M | 윈도우 최소화 | APPLE |
| Ctrl+Alt+V (골라 붙이기) | ⌘⌥V | Finder에서 파일 이동(앱 안에선 영향 적음) | APPLE |
| Ctrl+G,? (보기 chord) | ⌘G | 다시 찾기(앱 관례, 시스템 전역 아님) | APPLE |

- 네이티브 앱(WKWebView)에서는 ⌘Q/⌘H/⌘W/⌘M 같은 키가 앱 메뉴의 키 등가물로 먼저 소비될 수 있다. 한컴 키를 ⌘로 받으려면 해당 메뉴 키를 바꾸거나, 한컴 Mac판처럼 연속 키(Q,·W,·M,·N,·K,·G,)를 ⌃로 받는 쪽이 안전하다 — 이 문장은 설계 권고이며 동작은 실기 확인 필요.
- ⌃Space·⌃←/→·⌃↑/↓·fn+F11·⌃F2~F8은 시스템이 먼저 가로채므로 앱이 키를 받지 못한다(사용자가 시스템 설정에서 끄지 않는 한).
