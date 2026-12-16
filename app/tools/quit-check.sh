#!/bin/bash
# 끄기 멈춤 점검 (개발용 빌드 전용). 숨긴 채, 점검 전용 저장소, 문서 복사본만 쓴다.
# 사용: app/tools/quit-check.sh <개발용 OpenHWP.app> <원본 hwp|hwpx> <모드>
#   모드: close-clean | close-dirty | close-race | quit-clean | quit-dirty | quit-race
#   race = 자동 저장이 도는 중에 닫기/종료
# 통과: "닫기 판정=닫음" 또는 "앱 종료", watchdog·시간 초과 없음
set -u
APP="$1"; SRC="$2"; MODE="$3"
WORK="$(mktemp -d)"; ext="${SRC##*.}"; cp "$SRC" "$WORK/t1.$ext"
# 샌드박스 앱의 diag.log는 앱 컨테이너 안이라 밖에서 못 읽는다 → 점검 출력(표준 출력)을 받는다
LOG="$WORK/out.log"; : > "$LOG"
open -g -j -n --stdout "$LOG" --stderr "$LOG" --env OPENHWP_FREEZETEST=1 --env FT_MODE="$MODE" -a "$APP" "$WORK/t1.$ext" --args -ApplePersistenceIgnoreState YES   # 지난 점검 창 복원 막기
for _ in $(seq 1 30); do sleep 1; pgrep -f "$APP/Contents/MacOS/OpenHWP" >/dev/null || break; done
pkill -f "$APP/Contents/MacOS/OpenHWP" && echo "(시간 초과로 종료)"
grep -E "freeze|watchdog|앱 종료" "$LOG" | cut -c1-200
cmp -s "$SRC" "$WORK/t1.$ext" && echo "파일: 그대로" || echo "파일: 저장됨"
rm -rf "$WORK"
