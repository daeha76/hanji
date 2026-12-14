#!/usr/bin/env bash
# rhwp-studio(에디터 화면)를 앱 번들용 오프라인 묶음으로 빌드한다.
#
# 원칙: 쓸 것만 쓴다 (plan.md §9)
#  - rhwp 저장소에서 필요한 폴더만 sparse로 받는다 (전체 5GB+ 대신 수십 MB)
#  - WASM 엔진은 직접 빌드하지 않고 npm @rhwp/core 를 그대로 쓴다
#  - AI 도우미(외부 API 접속)와 hwpctrl 호환 플러그인은 빼고 빌드한다
#
# 결과: web/dist/studio/index.html (+ bundle.json, 라이선스)
set -euo pipefail

RHWP_VERSION="0.9.2"
HERE="$(cd "$(dirname "$0")" && pwd)"
VENDOR="$HERE/.vendor"
SRC="$VENDOR/rhwp-$RHWP_VERSION"
OUT="$HERE/dist"

# 1) rhwp 소스 중 필요한 폴더만 (태그 고정)
if [ ! -d "$SRC/rhwp-studio" ]; then
  mkdir -p "$VENDOR"
  git -c advice.detachedHead=false clone --quiet --depth 1 --branch "v$RHWP_VERSION" --filter=blob:none --sparse \
    https://github.com/edwardkim/rhwp "$SRC"
fi
# 빌드에 필요한 경로만 (rhwp-studio 밖 참조는 소스 import를 전수 조사해 정한 목록)
#  - 루트 파일(LICENSE 등), vendor/npm: 저장소가 고정해 둔 수정판 npm 패키지
#  - src/renderer/square_gradient.sksl: 에디터가 ?raw 로 읽는 셰이더 1개 (Rust 소스 전체는 안 받음)
git -C "$SRC" sparse-checkout set --no-cone \
  '/*' '!/*/' \
  '/rhwp-studio/' '/rhwp-shared/' '/npm/editor/' '/assets/fonts/' '/vendor/npm/' \
  '/src/renderer/square_gradient.sksl'

# 1-1) OpenHWP 패치 (web/patches/*.patch, 번호 순서로 쌓인다)
#  - 0001: 데스크톱 앱에서 한컴 한글(Windows) 원래 단축키 사용
#  - 0002: 한컴 편집 동작(한 줄 지우기, 문단 처음/끝, 한 쪽 이동, 문단 여백 조절)
#  패치가 서로 같은 파일을 고치므로 "이미 적용됨" 판정을 패치마다 하지 않는다. 모두 적용된 상태면
#  그대로 두고, 아니면 에디터 소스를 태그 원본으로 되돌린 뒤 처음부터 다시 쌓는다.
#  주의: .vendor 안에서 직접 고친 내용은 이때 사라진다. 고칠 것은 패치 파일로 남긴다.
patches=("$HERE"/patches/*.patch)
all_applied=1
for ((i=${#patches[@]}-1; i>=0; i--)); do
  if ! git -C "$SRC" apply --reverse --check "${patches[$i]}" 2>/dev/null; then all_applied=0; break; fi
  # 위 패치를 임시로 걷어 낸 상태에서 다음(앞) 패치를 검사한다
  git -C "$SRC" apply --reverse "${patches[$i]}"
done
# 검사하느라 걷어 낸 패치를 다시 쌓는다
for ((j=i+1; j<${#patches[@]}; j++)); do git -C "$SRC" apply "${patches[$j]}"; done
if [ "$all_applied" = 1 ]; then
  echo "패치 이미 적용됨: ${#patches[@]}개"
else
  git -C "$SRC" checkout -- rhwp-studio
  git -C "$SRC" clean -fdq -- rhwp-studio/src rhwp-studio/tests
  for patch in "${patches[@]}"; do
    git -C "$SRC" apply "$patch"
    echo "패치 적용: $(basename "$patch")"
  done
fi

# 2) WASM 엔진: npm 배포본을 ../pkg 자리에 둔다 (설치 스크립트 실행 안 함)
if [ ! -f "$SRC/pkg/rhwp_bg.wasm" ]; then
  tmp="$(mktemp -d)"
  (cd "$tmp" && npm pack --silent --ignore-scripts "@rhwp/core@$RHWP_VERSION" >/dev/null)
  mkdir -p "$SRC/pkg"
  tar xzf "$tmp"/rhwp-core-*.tgz -C "$SRC/pkg" --strip-components 1
  rm -rf "$tmp"
fi

# 3) 에디터 빌드 의존성 (잠금 파일 그대로, 설치 스크립트 실행 안 함)
if [ ! -d "$SRC/rhwp-studio/node_modules/vite" ]; then
  npm ci --prefix "$SRC/rhwp-studio" --ignore-scripts --no-audit --no-fund
fi

# 4) 데스크톱 오프라인 묶음 빌드 (외부 웹폰트·PWA 꺼짐)
rm -rf "$OUT"
RHWP_WITHOUT_AI=1 RHWP_WITHOUT_HWPCTRL=1 \
  node "$SRC/rhwp-studio/build-desktop.mjs" "$OUT"

# 5) 앱에 필요 없는 데모 샘플 문서 제거 (6.7MB). 글꼴은 화면 품질에 직결되어 유지.
rm -r -- "$OUT/studio/samples"

du -sh "$OUT"
