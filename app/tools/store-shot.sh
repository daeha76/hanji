#!/bin/zsh
# 스토어 스크린샷 만들기 (개발용 빌드 필요, 화면 녹화 권한 불필요)
#   app/tools/store-shot.sh <개발용 Hanji.app> <문서.hwp|hwpx> <결과.png> [dark]
# 앱이 백그라운드로 문서를 열어 1440×900 창의 편집 화면을 2880×1800 PNG로 찍고 종료한다(ShotTest.swift).
set -euo pipefail
APP=$1; DOC=$2; OUT=$3; DARK=0; [[ "${4:-}" == dark ]] && DARK=1
LOG=$(mktemp -t hanji-shot)
open -g -n -W -a "$APP" --env OPENHWP_SHOT=$(basename "$OUT") --env OPENHWP_SHOT_DARK=$DARK --stdout "$LOG" --stderr "$LOG" "$DOC" \
  --args -ApplePersistenceIgnoreState YES
grep "^\[shot\]" "$LOG" | cut -c1-200
grep "^\[shot-data\]" "$LOG" | cut -c13- | base64 -d > "$OUT"
rm -f "$LOG"
sips -g pixelWidth -g pixelHeight "$OUT" | tail -2
