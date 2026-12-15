# NOTICE — 서드파티 고지

OpenHWP는 아래 오픈소스를 **활용**하는 독립 프로젝트예요. 업스트림 저장소를 포크하거나 수정해서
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

## 글꼴

글꼴 파일은 이 저장소에 들어 있지 않아요. `web/build.sh`가 rhwp 저장소에서 받아 앱에 넣으며,
각 글꼴의 라이선스(대부분 SIL OFL 1.1)는 rhwp의 `THIRD_PARTY_LICENSES.md`에 정리돼 있어요.

## 테스트 샘플

`core/tests/fixtures/`의 문서는 hwplib·hwpxlib 저장소(Apache-2.0)에서 가져왔어요.
출처와 커밋은 [`core/tests/fixtures/NOTICE.md`](core/tests/fixtures/NOTICE.md)에 있어요.

## 상표

"한글", "한컴", "HWP", "HWPX"는 주식회사 한글과컴퓨터의 등록 상표예요.
OpenHWP는 한글과컴퓨터와 관련이 없고, 보증이나 후원을 받지 않는 독립 프로젝트예요.
