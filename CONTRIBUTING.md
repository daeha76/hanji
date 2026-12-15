# 기여 안내 (Contributing)

OpenHWP에 관심 가져 주셔서 고마워요! 이슈와 PR은 한국어·영어 모두 괜찮아요.
(English is welcome in issues and pull requests.)

## 무엇을 도울 수 있나요

- **버그 제보**: 멈춤, 저장 문제, 화면 깨짐 등
- **한컴과 다른 동작 알려 주기**: "한글에서는 이 키가 이렇게 동작하는데 OpenHWP는 다르다"
- **문서 개선**: README, 사용법, 오타
- **코드 기여**: `good first issue`, `help wanted` 라벨부터 시작해 보세요

큰 변경(새 기능, 구조 변경)은 PR 전에 이슈로 먼저 의견을 나눠 주세요. 방향이 맞는지 미리 확인하면 서로 시간을 아낄 수 있어요.

## 문서 파일을 올릴 때 주의

**개인정보나 업무 내용이 담긴 실제 문서는 올리지 마세요.** 공개 저장소의 이슈·PR은 누구나 볼 수 있어요.
재현용 문서가 필요하면 같은 문제가 나는 **새 문서를 직접 만들어서** 올려 주세요.

## 개발 환경

- macOS 14 이상(Apple Silicon), Xcode, Rust(`rustup`), Node.js, XcodeGen
- 빌드·테스트 명령은 [README](README.md#소스에서-빌드)를 봐 주세요.

## 저장소 구조와 어디를 고치면 되나요

| 고치려는 것 | 위치 |
|---|---|
| 맥 앱 동작(창, 저장, 메뉴) | `app/OpenHWP/` |
| Quick Look 미리보기 | `app/QuickLook/`, `app/HwpKit/` |
| 저장 검증, 네이티브 엔진 연결 | `core/` (Rust) |
| 에디터 화면, 한컴 단축키 | `web/patches/` (rhwp-studio에 얹는 패치) |
| 문서 | `README*.md`, `docs/` |

### 에디터(rhwp-studio) 고치기

에디터 화면은 rhwp 저장소의 코드를 받아 와서 패치로 고쳐요. `web/.vendor/` 안에서 직접 고친 내용은
다음 빌드 때 사라지니, 꼭 패치 파일로 남겨 주세요.

1. `web/build.sh`로 소스를 받아 기존 패치를 적용해요.
2. `web/.vendor/rhwp-0.9.2/rhwp-studio`에서 고쳐요.
3. 바뀐 내용을 다음 번호의 패치로 만들어요: `git -C web/.vendor/rhwp-0.9.2 diff > web/patches/00NN-설명.patch`
   (기존 패치 위에 쌓인 변경만 담기도록 주의해 주세요.)
4. `web/build.sh`를 다시 돌려 처음부터 적용되는지 확인해요.

엔진(rhwp) 자체의 버그라면 [rhwp 저장소](https://github.com/edwardkim/rhwp)에 제보하는 게 더 좋을 수 있어요.

## PR 보내기

1. 저장소를 포크하고 브랜치를 만들어요 (`fix/save-hang`, `feat/table-keys` 처럼).
2. 변경하고 테스트를 돌려요.
   - `cd core && cargo test && cargo clippy --all-targets -- -D warnings`
   - Swift를 고쳤다면 `cd app/HwpKit && swift test`, 앱 빌드
   - 패치를 고쳤다면 `web/build.sh`
3. PR 템플릿을 채워서 보내요. 화면이 바뀌면 전후 스크린샷을 붙여 주세요.
4. 자동 검사(빌드·테스트·린트·CodeQL·의존성 검토)가 돌아요. 처음 기여하는 분의 PR은 메인테이너가
   승인한 뒤에 검사가 시작돼요.
5. 메인테이너가 검토하고 병합해요. 병합은 squash 방식이에요.

### 커밋 메시지

무엇을 왜 바꿨는지 한 줄로 써 주세요. 한국어·영어 모두 괜찮아요.

### AI 도구를 쓴 경우

AI 도구(Claude, Copilot 등)의 도움을 받아도 괜찮아요. 다만 **제출하는 코드는 직접 이해하고 검증해 주세요.**
AI가 많이 작성했다면 PR 설명에 적어 주시거나 커밋에 `Co-Authored-By` 줄을 남겨 주세요.

## 라이선스

기여한 내용은 이 저장소의 [MIT 라이선스](LICENSE)로 배포돼요. PR을 보내면 이에 동의한 것으로 봐요.

## 행동 강령

모든 참여자는 [행동 강령](CODE_OF_CONDUCT.md)을 지켜 주세요.
