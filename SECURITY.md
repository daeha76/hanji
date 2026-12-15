# 보안 정책 (Security Policy)

## 지원 버전

베타 단계라서 `main` 브랜치의 최신 버전만 보안 수정을 받아요.

## 취약점 제보

**보안 문제는 공개 이슈로 올리지 마세요.**

GitHub의 [비공개 취약점 제보](https://github.com/daeha76/openhwp/security/advisories/new)로 알려 주세요.
(Please report vulnerabilities privately via GitHub Security Advisories.)

다음 내용을 적어 주시면 빠르게 확인할 수 있어요.

- 영향을 받는 기능과 버전(커밋)
- 재현 방법. 문서 파일이 필요하면 개인정보가 없는 재현용 파일로 첨부해 주세요.
- 예상되는 영향 (예: 악성 HWP 파일을 열면 앱 밖의 파일에 접근할 수 있음)

7일 안에 받았다는 답을 드리고, 수정 계획을 함께 알려 드릴게요.

## 범위

- OpenHWP 앱, Quick Look 확장, `core/`, `web/patches/`의 코드
- HWP 파일 파싱·렌더링 엔진(rhwp) 자체의 취약점은 [rhwp 저장소](https://github.com/edwardkim/rhwp/security)에도 함께 알려 주세요.
