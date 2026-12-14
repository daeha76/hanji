# OpenHWP

맥에서 HWP·HWPX 문서를 바로 열고 고치는 편집기예요. Windows 한글이나 유료 서비스 없이 동작해요.

- 편집: 오픈소스 [rhwp](https://github.com/edwardkim/rhwp) 엔진(MIT)과 에디터 화면(rhwp-studio)을 앱 안에서 오프라인으로 실행
- 저장: 열린 형식 그대로 저장, 쓰기 전에 엔진으로 다시 열어 검증, 처음 저장할 때 `.orig` 백업
- 미리보기: Finder 스페이스바(Quick Look)

계획과 결정 사항은 [plan.md](plan.md)에 있어요.

## 빌드

```bash
web/build.sh
```
```bash
cd app && xcodegen && xcodebuild -project OpenHWP.xcodeproj -scheme OpenHWP -configuration Release build
```

## 테스트

```bash
cd core && cargo test
```
```bash
cd core && cargo build --release && cd ../app/HwpKit && swift test
```

## 상표

"한글", "한컴", "HWP", "HWPX"는 주식회사 한글과컴퓨터의 등록 상표예요.
OpenHWP는 한글과컴퓨터와 관련이 없는 독립 프로젝트예요.

## 서드파티

- rhwp / rhwp-studio / @rhwp/core — MIT ([LICENSE](https://github.com/edwardkim/rhwp/blob/main/LICENSE))
- 테스트 샘플 — hwplib·hwpxlib 저장소(Apache-2.0), 출처는 `core/tests/fixtures/NOTICE.md`
