#!/usr/bin/env bash
# OpenHWP 맥 앱 릴리스 빌드 (규칙: docs/release-rules.md, APP-RELEASE-INFO.md)
# 번호 올리기 → 커밋·푸시로 번호 예약 → 깨끗한 HEAD로 아카이브 → 같은 번호로
#   appstore: App Store Connect 업로드(TestFlight·심사용. 심사 제출은 사람이 확인 후 직접)
#   dmg     : HanjiDirect(Sparkle 자동 업데이트 포함) → Developer ID 서명 → 공증 → DMG → Drive 보관
#             → GitHub Releases "초안"에 DMG와 appcast.xml(업데이트 알림) 첨부. 공개는 사람이 직접 Publish
#             공개(Publish)하면 그 릴리스가 latest가 되어 설치된 DMG판들이 업데이트를 받는다
#
#   tool/release.sh                     # 둘 다, 사소한 수정: 빌드 번호만 +1
#   tool/release.sh appstore            # 앱스토어만
#   BUMP=content tool/release.sh dmg    # 내용 추가: 0.21.x
#   BUMP=category tool/release.sh       # 카테고리 추가: 0.x.0
#
# 인증 (비밀은 저장소 밖에만): App Store Connect API 키
#   ~/.appstoreconnect/openhwp.env 에 ASC_KEY_ID=… / ASC_ISSUER_ID=…  (키 파일: ~/.appstoreconnect/AuthKey_<ID>.p8)
#   키가 없으면 Xcode 계정으로 서명하고, 공증은 NOTARY_PROFILE(기본 openhwp-notary) 키체인 프로필을 쓴다.
# 그 밖: GH_RELEASE=0 (GitHub 초안 안 만듦), REUSE_NUM=1 (번호를 안 올리고 지금 번호로 다시: 아직 낸 적 없는 번호만)
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$(pwd)
source tool/release-lib.sh

APP=openhwp
TEAM=2C743C9Y8K
YML=app/project.yml
WORK="$ROOT/build/release"
NOTARY_PROFILE=${NOTARY_PROFILE:-openhwp-notary}
REPO=daeha76/hanji
SPM="$ROOT/build/spm"                         # Swift 패키지 캐시 (Sparkle 도구 bin/ 도 여기)
SPARKLE_BIN="$SPM/artifacts/sparkle/Sparkle/bin"
SPARKLE_ACCOUNT=hanji                         # 업데이트 서명 비밀 키: 키체인(generate_keys --account hanji)

targets=("$@"); (( ${#targets[@]} )) || targets=(appstore dmg)
for t in "${targets[@]}"; do [[ $t =~ ^(appstore|dmg)$ ]] || { echo "모르는 종류: $t (appstore|dmg)" >&2; exit 1; }; done
want() { [[ " ${targets[*]} " == *" $1 "* ]]; }

yml_get() { sed -nE "s/^ *$1: *\"([^\"]*)\".*/\1/p" "$YML" | head -1; }
yml_set() { sed -i '' -E "s/^( *$1: *)\"[^\"]*\"/\1\"$2\"/" "$YML"; }

# ── 인증 ────────────────────────────────────────────────────────────────
ENV_FILE="$HOME/.appstoreconnect/openhwp.env"
[[ -f "$ENV_FILE" ]] && source "$ENV_FILE"
auth=(-allowProvisioningUpdates)
notary_auth=(--keychain-profile "$NOTARY_PROFILE")
if [[ -n "${ASC_KEY_ID:-}" && -n "${ASC_ISSUER_ID:-}" ]]; then
  KEY="$HOME/.appstoreconnect/AuthKey_$ASC_KEY_ID.p8"
  [[ -f "$KEY" ]] || { echo "✗ API 키 파일이 없어요: $KEY" >&2; exit 1; }
  auth+=(-authenticationKeyPath "$KEY" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")
  notary_auth=(--key "$KEY" --key-id "$ASC_KEY_ID" --issuer "$ASC_ISSUER_ID")
fi

# ── 0) 미리 확인 (번호를 올리기 전에 멈출 것은 여기서) ─────────────────────
if want dmg && ! xcrun notarytool history "${notary_auth[@]}" >/dev/null 2>&1; then
  echo "✗ 공증 자격이 없어요. API 키(~/.appstoreconnect/openhwp.env) 또는" >&2
  echo "  xcrun notarytool store-credentials $NOTARY_PROFILE --apple-id <Apple ID> --team-id $TEAM" >&2
  exit 1
fi
if [[ -n "$(git status --porcelain -- web core)" ]]; then
  echo "✗ web/ 또는 core/에 커밋 안 된 변경이 있어요. 릴리스는 커밋된 코드로만 만들어요." >&2; exit 1
fi
if want dmg; then
  xcodebuild -resolvePackageDependencies -project app/OpenHWP.xcodeproj -clonedSourcePackagesDirPath "$SPM" -quiet 2>/dev/null \
    || { (cd app && xcodegen -q) && xcodebuild -resolvePackageDependencies -project app/OpenHWP.xcodeproj -clonedSourcePackagesDirPath "$SPM" -quiet; }
  "$SPARKLE_BIN/generate_keys" --account "$SPARKLE_ACCOUNT" -p >/dev/null 2>&1 || {
    echo "✗ Sparkle 업데이트 서명 키가 키체인에 없어요 (generate_keys --account $SPARKLE_ACCOUNT)" >&2; exit 1; }
fi
want dmg && release_dir "$APP" >/dev/null   # Drive 폴더가 없으면 빌드 전에 멈춤
release_preflight

# ── 1) 번호 (빌드 번호는 늘 +1, 버전 이름은 BUMP) ────────────────────────────
name=$(yml_get MARKETING_VERSION); num=$(yml_get CURRENT_PROJECT_VERSION)
if [[ "${REUSE_NUM:-}" != 1 ]]; then
  read -r name num <<< "$(next_version "$name" "$num")"
  want dmg && assert_new_build "$APP" "$num"
  yml_set MARKETING_VERSION "$name"; yml_set CURRENT_PROJECT_VERSION "$num"
  commit_version "OpenHWP $name ($num) 릴리스 빌드 번호" "$YML"
fi
TAG="v$name+$num"
echo "▶ OpenHWP $name ($num): ${targets[*]}"

# ── 2) 깨끗한 HEAD 사본에서 아카이브 ─────────────────────────────────────────
# 에디터 묶음·코어는 원래 저장소에서 빌드(캐시 재사용), 앱은 HEAD를 꺼낸 사본에서 빌드한다
# (작업 중인 커밋 안 된 앱 코드가 배포본에 섞이지 않게)
web/build.sh >/dev/null
CARGO_QUIET=1 app/scripts/build-core.sh   # 코어 유니버설(arm64 + x86_64)
rm -rf "$WORK"; mkdir -p "$WORK/src"
git archive HEAD | tar -x -C "$WORK/src"
ln -s "$ROOT/web/dist" "$WORK/src/web/dist"
ln -s "$ROOT/core/target" "$WORK/src/core/target"
(cd "$WORK/src/app" && xcodegen -q)
# 앱스토어판(OpenHWP)과 직접 배포판(HanjiDirect, Sparkle 포함)은 따로 아카이브한다
archive() { # <스킴> <아카이브 이름>
  xcodebuild -project "$WORK/src/app/OpenHWP.xcodeproj" -scheme "$1" -configuration Release \
    -clonedSourcePackagesDirPath "$SPM" -archivePath "$WORK/$2.xcarchive" "${auth[@]}" archive -quiet
}
want appstore && archive OpenHWP OpenHWP
want dmg && archive HanjiDirect HanjiDirect

export_plist() { # <method> [destination]
  cat > "$WORK/export-$1.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>$1</string>
  <key>destination</key><string>${2:-export}</string>
  <key>signingStyle</key><string>automatic</string>
  <key>teamID</key><string>$TEAM</string>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict></plist>
EOF
  echo "$WORK/export-$1.plist"
}

# ── 3) 앱스토어: App Store Connect에 업로드 (심사 제출은 하지 않음) ──────────────
if want appstore; then
  xcodebuild -exportArchive -archivePath "$WORK/OpenHWP.xcarchive" -exportPath "$WORK/appstore" \
    -exportOptionsPlist "$(export_plist app-store-connect upload)" "${auth[@]}" -quiet
  echo "  → App Store Connect 업로드: $name ($num). 처리 후 TestFlight·심사 제출은 App Store Connect에서 직접"
fi

# ── 4) DMG: Developer ID → 공증 → 스테이플 ─────────────────────────────────
if want dmg; then
  xcodebuild -exportArchive -archivePath "$WORK/HanjiDirect.xcarchive" -exportPath "$WORK/export" \
    -exportOptionsPlist "$(export_plist developer-id)" "${auth[@]}" -quiet
  APP_PATH="$WORK/export/Hanji.app"
  codesign --verify --deep --strict "$APP_PATH"
  # grep -q가 먼저 끝나면 pipefail에 걸리므로 출력을 받아 두고 검사한다
  sig=$(codesign -dvv "$APP_PATH" 2>&1)   # 서명자(Authority)는 -dvv부터 나온다
  [[ "$sig" == *"Authority=Developer ID Application"* ]] || { echo "✗ Developer ID 서명이 아니에요" >&2; exit 1; }
  [[ -d "$APP_PATH/Contents/Frameworks/Sparkle.framework" ]] || { echo "✗ DMG판에 Sparkle이 없어요" >&2; exit 1; }

  notarize() { xcrun notarytool submit "$1" "${notary_auth[@]}" --wait --timeout 8h; }   # 새 팀의 첫 공증은 몇 시간 걸리기도 한다
  # 앱을 먼저 공증·스테이플해 두면 DMG 밖으로 꺼낸 뒤 인터넷 없이 처음 열어도 통과한다
  ditto -c -k --keepParent "$APP_PATH" "$WORK/Hanji.zip"
  notarize "$WORK/Hanji.zip"
  xcrun stapler staple "$APP_PATH"

  DMG="$WORK/Hanji-$name-$num.dmg"
  mkdir -p "$WORK/dmg"; cp -R "$APP_PATH" "$WORK/dmg/"; ln -s /Applications "$WORK/dmg/Applications"
  hdiutil create -quiet -volname "한지 $name" -srcfolder "$WORK/dmg" -fs HFS+ -format UDZO "$DMG"
  # DMG 자체 서명은 키체인에 Developer ID 키가 있을 때만 (클라우드 서명이면 건너뜀, 공증·스테이플은 그대로 됨)
  ident=$(security find-identity -v -p codesigning | sed -nE 's/.*"(Developer ID Application: [^"]+)".*/\1/p' | head -1)
  [[ -n "$ident" ]] && codesign --sign "$ident" --timestamp "$DMG"
  notarize "$DMG"
  xcrun stapler staple "$DMG"
  spctl -a -t open --context context:primary-signature -v "$DMG"

  # 업데이트 알림(appcast.xml): 이 DMG 하나를 가리키고, Sparkle 비밀 키로 서명한다
  APPCAST="$WORK/appcast.xml"
  tool/make-appcast.sh "$DMG" "$name" "$num" \
    "https://github.com/$REPO/releases/download/${TAG//+/%2B}/$(basename "$DMG")" \
    "https://github.com/$REPO/releases/tag/${TAG//+/%2B}" \
    "$SPARKLE_BIN/sign_update" "$SPARKLE_ACCOUNT" > "$APPCAST"

  publish_release "$APP" "$APP" "$name" "$num" "$DMG"
  if [[ "${GH_RELEASE:-1}" == 1 ]]; then
    # prerelease로 만들지 않는다: 공개하면 latest가 되어야 설치된 앱이 appcast를 찾는다(releases/latest/download)
    gh release create "$TAG" "$DMG" "$APPCAST" --draft --target "$(git rev-parse HEAD)" \
      --title "한지 $name (빌드 $num) 베타" --notes-file tool/release-notes.md
    echo "  → GitHub Releases 초안: $TAG (Publish하면 DMG판 사용자에게 업데이트 알림이 가요)"
  fi
fi
echo "✓ 완료: $name ($num)"
