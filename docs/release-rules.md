# 릴리스 규칙: 버전·빌드 번호와 파일 보관

> 모든 앱 저장소에 같은 규칙 (대하 결정 2026-12-12). 고칠 땐 다른 저장소도 같이.

## 1. 버전·빌드 번호

> 대하 결정 2026-12-16, 모든 앱 공통 (이전: 빌드마다 1.0.x와 빌드 번호를 둘 다 +1).

버전 = `MAJOR.MINOR.PATCH+BUILD` (예: `2.1.1+161`)

| 바뀐 것 | 올리는 자리 | 예 | 명령 |
|---|---|---|---|
| 사소한 수정 (버그, 문구, 작은 UI) | 빌드 번호만 | 2.1.1+161 → 2.1.1+162 | `tool/release.sh` (기본) |
| 내용 추가 (기존 카테고리 안에서 내용이 늘어남) | PATCH | 2.1.1+162 → 2.1.2+163 | `BUMP=content tool/release.sh` |
| 카테고리 추가 (새 카테고리·화면 묶음·기능) | MINOR, PATCH는 0으로 | 2.1.2+163 → 2.2.0+164 | `BUMP=category tool/release.sh` |
| 앱 성격이 바뀜 (로그인·유료 전환, 데이터 호환 깨짐) | MAJOR, 나머지 0 | 2.2.0 → 3.0.0 | 대하에게 먼저 물어봄 |

- **빌드 번호는 릴리스 빌드마다 무조건 +1.** 버전을 무엇을 올리든 되돌리거나 다시 쓰지 않는다 (Play versionCode·iOS 빌드 번호는 이전보다 커야 함).
- 이유: App Store Connect TestFlight는 버전 이름마다 묶음을 만든다. 사소한 수정에 버전 이름을 올리면 묶음이 계속 쌓인다. 버전 이름은 그대로 두고 빌드 번호만 올리면 한 묶음 아래에 빌드만 쌓인다.
- 번호는 `tool/release.sh`만 올린다 (손으로 고치지 않음, main에서만, 커밋·푸시로 번호 예약). iOS·Android·워치는 한 빌드에서 같은 번호.
- 어느 쪽인지 애매하면 빌드 전에 "이번은 내용 추가(x.y.z+1)로 올릴까요?"라고 대하에게 묻는다.
- 시작 버전은 앱마다 대하가 정한다 (OpenHWP: 0.21.27 (빌드 326)부터, 대하 결정 2026-12-16).

- **번호는 다시 쓰지 않는다.** 스토어용이든 기기 직접 설치용이든 릴리스 빌드는 모두 올린다. 그래야 스토어가 거부하지 않고 기기에도 덮어 설치된다. `flutter run` 같은 디버그 실행은 올리지 않는다.
- **한 번의 빌드에서는 iOS·Android·워치가 같은 번호를 쓴다.** Apple Watch 앱은 아이폰 앱과 번호가 같아야 하고, "N번 빌드"가 어느 기기에서나 같은 코드여야 추적이 쉽다. Android만 다시 빌드하면 iOS 번호가 하나 비는데, 이건 괜찮다.
- **갤럭시워치(Wear OS)는 versionCode = 1,000,000 + N.** 폰 앱과 패키지가 같아서 Play에서 번호가 겹치면 안 된다. 버전 파일에서 자동으로 계산한다.
- **번호는 빌드 스크립트만 올린다.** 손으로 고치지 않는다. 스크립트가 하는 일:
  1. main에서 `git pull`
  2. 번호 +1
  3. Drive에 보관된 번호보다 큰지 확인
  4. 커밋·푸시해서 번호를 예약
  5. 빌드
  6. Drive에 보관
- 브랜치에서는 번호를 올리지 않는다. 세션마다 브랜치에서 올리면 같은 번호가 두 번 나온다. 꼭 필요할 때만 `ALLOW_BRANCH=1`.

## 2. 릴리스 파일 보관 (Google Drive)

- 보관 위치: Mac Google Drive 데스크톱 앱의 `내 드라이브/Releases/<앱>/`
- 파일 이름: `<앱>-<버전>-<번호>.<확장자>`. 워치 apk는 `<앱>-wear-…`
- 같은 앱·같은 종류의 옛 파일은 지워서 최신 하나만 남긴다.
- 바탕화면, Downloads, 그 밖의 다른 곳에는 두지 않는다. 저장소 `build/` 폴더만 예외.
- 아이폰 빌드는 TestFlight로 올리고, Drive에는 두지 않는다.
- Drive 앱이나 동기화 폴더가 없으면 스크립트가 멈춘다. 그러면 Claude는 사용자에게 물어본다. 다른 곳에 두려면 `RELEASES_DIR=<경로>`.
- 공통 함수: `tool/release-lib.sh`

## 3. 이 저장소 (OpenHWP 맥 앱)

| 항목 | 값 |
|---|---|
| 버전 파일 | `app/project.yml`의 `MARKETING_VERSION`(버전 이름), `CURRENT_PROJECT_VERSION`(빌드 번호) |
| 시작 버전 | 0.21.27 (빌드 326). 첫 `tool/release.sh`가 325 → 326으로 올린다 |
| 번들 ID | `dev.openhwp.OpenHWP` (확장: `.QuickLook`, `.Thumbnail`) |
| 팀 ID | `2C743C9Y8K` |
| Drive 폴더 | `Releases/openhwp/` (DMG만) |
| GitHub | 태그 `v<버전>+<빌드>`, Releases에 **초안**으로만 올림 |

```
tool/release.sh              # 앱스토어 업로드 + DMG (같은 번호)
tool/release.sh appstore     # 앱스토어만
tool/release.sh dmg          # DMG만
```

- **앱스토어**: App Store Connect에 업로드까지만 한다. TestFlight 배포·심사 제출·출시는 App Store Connect에서 대하 확인 후 직접.
- **DMG**: Developer ID 서명 → 공증 → 스테이플 → Drive 보관 → GitHub Releases 초안. 공개(Publish)는 대하 확인 후 직접.
- **DMG 자동 업데이트(Sparkle)**: DMG판은 `HanjiDirect` 타깃(앱스토어판 `OpenHWP` + Sparkle)으로 만든다. 앱스토어판에는 Sparkle이 들어가지 않는다.
  - 릴리스 초안에 DMG와 `appcast.xml`(Sparkle 비밀 키로 서명)을 같이 올린다. 앱은 `releases/latest/download/appcast.xml`을 하루 한 번 확인하므로, **초안을 Publish하는 순간** 설치된 DMG판에 업데이트 알림이 간다. 그래서 초안은 prerelease로 만들지 않는다(prerelease는 latest가 안 된다).
  - 비밀 키는 대하 맥 키체인에만 있다(`generate_keys --account hanji`). 공개 키는 `app/project.yml`의 `SPARKLE_PUBLIC_KEY`. 키를 잃으면 이미 설치된 앱은 새 업데이트를 믿지 못하니 키체인 백업을 지킨다.
  - 처음 서명할 때 키체인 접근 창이 뜨면 "항상 허용"을 누른다.
- 두 배포본은 같은 샌드박스 앱이다. 원본 백업(.orig)은 앱 전용 폴더에 둔다(`app/OpenHWP/OrigBackup.swift`).
- 빌드는 HEAD를 꺼낸 깨끗한 사본(`build/release/src`)에서 한다. 커밋 안 된 앱 코드는 배포본에 들어가지 않는다.
- 인증 정보는 저장소 밖에만: `~/.appstoreconnect/openhwp.env`(`ASC_KEY_ID`, `ASC_ISSUER_ID`)와 `~/.appstoreconnect/AuthKey_<ID>.p8`. **절대 커밋하지 않는다.**
