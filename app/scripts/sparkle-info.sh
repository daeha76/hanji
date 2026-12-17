#!/usr/bin/env bash
# 직접 배포판(HanjiDirect)만: 빌드된 Info.plist에 Sparkle 설정을 넣는다(서명 전 단계).
# 앱스토어판 Info.plist에는 업데이트 관련 키가 들어가지 않게 원본 OpenHWP/Info.plist는 그대로 둔다.
set -euo pipefail
PLIST="$TARGET_BUILD_DIR/$INFOPLIST_PATH"
case "$SPARKLE_PUBLIC_KEY" in ""|__*) echo "error: SPARKLE_PUBLIC_KEY가 비어 있어요(app/project.yml)" >&2; exit 1;; esac
set_key() { # <키> <형식> <값>
  /usr/libexec/PlistBuddy -c "Delete :$1" "$PLIST" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Add :$1 $2 $3" "$PLIST"
}
set_key SUFeedURL string "$SPARKLE_FEED_URL"
set_key SUPublicEDKey string "$SPARKLE_PUBLIC_KEY"
set_key SUEnableInstallerLauncherService bool true
set_key SUEnableAutomaticChecks bool true
set_key SUScheduledCheckInterval integer 86400   # 하루에 한 번
