# shellcheck shell=bash
# 릴리스 공통 함수 (모든 앱 저장소에 같은 내용. 고칠 땐 다른 저장소도 같이).
# 규칙: docs/release-rules.md
#
#   source tool/release-lib.sh
#   release_preflight                       # main에서 최신으로 받은 상태인지
#   read -r NAME NUM <<< "$(next_version 2.1.1 161)"   # → 2.1.1 162 (BUMP=content: 2.1.2 162, BUMP=category: 2.2.0 162)
#   assert_new_build <앱> <번호>             # Drive 보관 번호보다 커야 통과
#   publish_release <앱> <종류> <버전> <번호> <파일>   # Drive에 복사, 같은 종류 옛 파일 삭제

# Google Drive 데스크톱 앱의 "내 드라이브/Releases". 못 찾으면 실패(빌드를 멈추고 사용자에게 물어볼 것).
releases_root() {
  if [[ -n "${RELEASES_DIR:-}" ]]; then echo "$RELEASES_DIR"; return 0; fi
  [[ -d "/Applications/Google Drive.app" ]] || return 1
  local d
  for d in "$HOME"/Library/CloudStorage/GoogleDrive-*/"내 드라이브" "$HOME"/Library/CloudStorage/GoogleDrive-*/"My Drive"; do
    [[ -d "$d" ]] && { echo "$d/Releases"; return 0; }
  done
  return 1
}

release_dir() { # <앱>
  local root
  root=$(releases_root) || {
    echo "✗ Google Drive 앱이나 동기화 폴더(내 드라이브)를 못 찾았어요. 빌드를 멈춥니다." >&2
    echo "  Drive 앱을 켜 주거나, 보관할 곳을 RELEASES_DIR=<경로> 로 알려 주세요." >&2
    return 1
  }
  mkdir -p "$root/$1" && echo "$root/$1"
}

# 다음 버전 (대하 결정 2026-12-16, 규칙: docs/release-rules.md 1장). 빌드 번호는 늘 +1.
#   BUMP=build(기본)  사소한 수정    2.1.1+161 → 2.1.1+162
#   BUMP=content      내용 추가      2.1.1+162 → 2.1.2+163
#   BUMP=category     카테고리 추가  2.1.2+163 → 2.2.0+164
# 다음 버전: BUMP=build(기본)|content|category
next_version() { # <버전 이름> <빌드 번호>
  local major minor patch
  IFS=. read -r major minor patch <<< "$1"
  case "${BUMP:-build}" in
    build)    ;;
    content)  patch=$(( ${patch:-0} + 1 )) ;;
    category) minor=$(( minor + 1 )); patch=0 ;;
    *) echo "모르는 BUMP: $BUMP (build|content|category)" >&2; return 1 ;;
  esac
  echo "$major.$minor.${patch:-0} $(( $2 + 1 ))"
}

# Drive 폴더에 있는 파일(<종류>-<버전>-<번호>.<확장자>) 중 가장 큰 빌드 번호. 없으면 0.
last_released_build() { # <앱>
  local dir f n max=0
  dir=$(release_dir "$1") || return 1
  for f in "$dir"/*; do
    [[ -f "$f" ]] || continue
    n=$(basename "$f" | sed -nE 's/^.+-[0-9]+(\.[0-9]+)*-([0-9]+)\.[A-Za-z]+$/\2/p')
    [[ -n "$n" ]] && (( n > max )) && max=$n
  done
  echo "$max"
}

assert_new_build() { # <앱> <새 번호>
  local last
  last=$(last_released_build "$1") || return 1
  if (( $2 <= last )); then
    echo "✗ 새 빌드 번호($2)가 Drive에 보관된 마지막 번호($last)보다 크지 않아요. 번호는 다시 쓰지 않습니다." >&2
    echo "  git pull로 버전 파일을 최신으로 맞춘 뒤 다시 실행하세요." >&2
    return 1
  fi
}

# 번호를 올리기 전에: main 브랜치 + 원격 최신. 브랜치마다 번호를 올리면 같은 번호가 두 번 나온다.
release_preflight() {
  [[ "${ALLOW_BRANCH:-}" == 1 ]] && return 0
  local br
  br=$(git branch --show-current)
  [[ "$br" == main ]] || { echo "✗ 릴리스 빌드는 main에서만 해요 (지금: $br). 꼭 필요하면 ALLOW_BRANCH=1" >&2; return 1; }
  git pull -q --ff-only origin main || { echo "✗ git pull --ff-only 실패. main을 원격과 맞춘 뒤 다시 하세요" >&2; return 1; }
}

# 올린 번호를 바로 커밋·푸시해 "예약"한다 (빌드가 실패해도 그 번호는 다시 쓰지 않음).
commit_version() { # <메시지> <파일...>
  local msg=$1; shift
  git add -- "$@"
  git commit -q -m "$msg" -- "$@" && git push -q origin HEAD || echo "  (커밋·푸시 실패: 직접 해 주세요. 안 하면 다음 빌드에서 번호가 겹칠 수 있어요)" >&2
}

# Drive 보관: <앱>/<종류>-<버전>-<번호>.<확장자>, 같은 종류·확장자의 옛 파일은 지운다.
publish_release() { # <앱> <종류> <버전> <번호> <원본 파일>
  local app=$1 kind=$2 ver=$3 num=$4 src=$5 dir ext dest f
  [[ -f "$src" ]] || { echo "✗ 결과 파일이 없어요: $src" >&2; return 1; }
  dir=$(release_dir "$app") || return 1
  ext=${src##*.}
  dest="$dir/$kind-$ver-$num.$ext"
  cp "$src" "$dest"
  for f in "$dir/$kind"-*."$ext"; do
    [[ -f "$f" && "$f" != "$dest" ]] || continue
    [[ "$(basename "$f")" =~ ^${kind}-[0-9]+(\.[0-9]+)*-[0-9]+\.${ext}$ ]] && rm -f "$f"
  done
  echo "  → Drive: Releases/$app/$(basename "$dest")"
}

# pubspec.yaml의 version: <이름>+<번호>
pubspec_version() { grep -E '^version: ' "$1" | sed -E 's/^version: *//'; }
set_pubspec_version() { sed -i '' -E "s/^version: .*/version: $2+$3/" "$1"; }  # <파일> <이름> <번호>
