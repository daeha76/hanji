# NOTICE — 서드파티 고지

한지는 아래 오픈소스를 **활용**하는 독립 프로젝트예요. 업스트림 저장소를 포크하거나 수정해서
올리지 않고, 정해진 버전을 받아 와서 빌드할 때 우리 패치를 얹는 방식이에요.

## rhwp (엔진·에디터 화면)

- 저장소: https://github.com/edwardkim/rhwp
- 사용 버전: v0.9.2 (`core/Cargo.toml`, `web/build.sh`에 고정)
- 라이선스: MIT — Copyright (c) 2025-2026 Edward Kim
- 쓰는 부분
  - `rhwp` 크레이트: `core/`(Rust)가 의존성으로 사용
  - `@rhwp/core` WASM, `rhwp-studio` 에디터 화면: `web/build.sh`가 받아서 앱에 내장
- 우리가 고친 부분: `web/patches/*.patch`. rhwp-studio 소스를 수정하는 패치라서 그 부분은
  rhwp의 MIT 고지를 유지한 채 이 저장소의 MIT 라이선스로 배포해요.
- 빌드된 앱에는 rhwp의 `LICENSE`와 `THIRD_PARTY_LICENSES.md`(rhwp가 쓰는 라이브러리·글꼴 라이선스)가
  함께 들어가요(`app/project.yml` 참고).

## PDF 내보내기·인쇄 구조 (alhangeul-macos)

- 저장소: https://github.com/postmelee/alhangeul-macos (가져온 시점 커밋 `931fc24`, 2026-12-09)
- 라이선스: MIT — Copyright (c) 2025-2026 Taegyu Lee
- 쓰는 부분: 쪽 SVG를 화면 밖 WebView에서 한 쪽씩 PDF로 그려 묶는 구조, PDF 저장 대화상자·원자적 쓰기,
  인쇄 용지 방향 판단, PDFKit 인쇄 작업 설정. 코드를 그대로 쓰지 않고 한지 구조와 앱 샌드박스에 맞게
  옮겨 고쳤어요(`app/OpenHWP/PagePDFRenderer.swift`, `app/OpenHWP/PDFOutput.swift`).
- Spotlight 가져오기(`app/Spotlight/Importer.c`): CFPlugIn mdimporter 구조, 파일을 안전하게 읽는 방식
  (일반 파일만·크기 상한·읽는 중 바뀌면 거부), 다시 색인할 때 이전 본문을 지우는 계약을 그 저장소의
  `Sources/SpotlightImporter/Importer.m`에서 가져와 한지 코어(`hwp_extract_text`)에 맞게 C로 옮겼어요.
- 그 저장소의 이름·로고·글꼴 파일은 쓰지 않아요. 한지는 그 프로젝트와 관련이 없는 독립 프로젝트예요.

```text
MIT License

Copyright (c) 2025-2026 Taegyu Lee

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## 글꼴

글꼴 파일은 이 저장소에 들어 있지 않아요. `web/build.sh`가 rhwp 저장소에서 받아 앱에 넣으며,
각 글꼴의 라이선스(대부분 SIL OFL 1.1)는 rhwp의 `THIRD_PARTY_LICENSES.md`에 정리돼 있어요.

## 테스트 샘플

`core/tests/fixtures/`의 문서는 hwplib·hwpxlib 저장소(Apache-2.0)에서 가져왔어요.
출처와 커밋은 [`core/tests/fixtures/NOTICE.md`](core/tests/fixtures/NOTICE.md)에 있어요.

## 상표

"한글", "한컴", "HWP", "HWPX"는 주식회사 한글과컴퓨터의 등록 상표예요.
한지는 한글과컴퓨터와 관련이 없고, 보증이나 후원을 받지 않는 독립 프로젝트예요.
