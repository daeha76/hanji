#!/usr/bin/env bash
# Sparkle 업데이트 알림(appcast.xml)을 만든다. 항목은 이번 DMG 하나(가장 최신만 알리면 충분).
#   tool/make-appcast.sh <dmg> <버전 이름> <빌드 번호> <DMG 다운로드 URL> <릴리스 노트 URL> <sign_update 경로> <키 계정>
# DMG는 Sparkle 비밀 키(키체인, 또는 SPARKLE_KEY_FILE)로 서명하고, 앱은 Info.plist SUPublicEDKey로 확인한다.
set -euo pipefail
dmg=$1 name=$2 num=$3 url=$4 notes=$5 sign=$6 account=$7
# sign_update 출력: sparkle:edSignature="…" length="…"
key=(--account "$account")
[[ -n "${SPARKLE_KEY_FILE:-}" ]] && key=(--ed-key-file "$SPARKLE_KEY_FILE")   # 시험용
attrs=$("$sign" "${key[@]}" "$dmg")
[[ "$attrs" == *'sparkle:edSignature="'* && "$attrs" == *'length="'* ]] || { echo "✗ sign_update 실패: $attrs" >&2; exit 1; }
date=$(LC_ALL=C date -u '+%a, %d %b %Y %H:%M:%S +0000')
cat <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>한지</title>
    <item>
      <title>한지 $name</title>
      <pubDate>$date</pubDate>
      <sparkle:version>$num</sparkle:version>
      <sparkle:shortVersionString>$name</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>14.0</sparkle:minimumSystemVersion>
      <sparkle:fullReleaseNotesLink>$notes</sparkle:fullReleaseNotesLink>
      <enclosure url="$url" type="application/octet-stream" $attrs />
    </item>
  </channel>
</rss>
XML
