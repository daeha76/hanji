#!/usr/bin/env bash
# Xcode 빌드 전 단계: Rust 코어(libhwpcore.a)를 빌드하고 에디터 묶음이 있는지 확인한다.
set -euo pipefail
export PATH="$HOME/.cargo/bin:/opt/homebrew/bin:$PATH"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

(cd "$ROOT/core" && cargo build --release)

if [ ! -f "$ROOT/web/dist/studio/index.html" ]; then
  echo "error: 에디터 묶음이 없어요. 먼저 web/build.sh 를 실행하세요." >&2
  exit 1
fi
