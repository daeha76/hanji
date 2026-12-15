#!/bin/bash
# 멈춤 재현 점검 (개발용 빌드 전용). 사용자의 화면·평소 저장소를 건드리지 않는다.
#   점검 앱은 숨긴 채(-g -j) 뜨고, 점검 전용 저장소를 쓰며, 문서 복사본만 저장한다.
#   순서: 글자 입력 → 표 키(F5, ⌥→) → 자동 저장 중 입력 → 복귀 → 입력 (3회) → ⌘S → 사본 저장 → 닫기
# 사용: app/tools/freeze-check.sh <개발용 OpenHWP.app> <원본 hwp|hwpx>
# 통과: 마지막 줄이 "닫기 판정=닫음", "watchdog"·"시간 초과" 없음, 돌아온 뒤 inert=false
set -u
APP="$1"; SRC="$2"
WORK="$(mktemp -d)"; ext="${SRC##*.}"; cp "$SRC" "$WORK/t1.$ext"
LOG=~/Library/Logs/OpenHWP/diag.log; mkdir -p "$(dirname "$LOG")"; : > "$LOG"
open -g -j -n --env OPENHWP_FREEZETEST=1 -a "$APP" "$WORK/t1.$ext"
for _ in $(seq 1 45); do sleep 1; pgrep -f "$APP/Contents/MacOS/OpenHWP" >/dev/null || break; done
pkill -f "$APP/Contents/MacOS/OpenHWP" && echo "(시간 초과로 종료)"
grep -E "save\.|freeze|watchdog|js\.(error|onerror|rejection)" "$LOG" | cut -c26-240
rm -rf "$WORK"
