#!/usr/bin/env bash
# Xcode 빌드 전 단계: Rust 코어(libhwpcore.a)를 빌드하고 에디터 묶음이 있는지 확인한다.
# 유니버설: Apple Silicon(arm64)과 Intel(x86_64)을 따로 빌드해 lipo로 한 파일로 합친다.
#   결과: core/target/universal/libhwpcore.a  (HwpKit/Package.swift가 여기를 링크)
#   처음 한 번: rustup target add aarch64-apple-darwin x86_64-apple-darwin
set -euo pipefail
export PATH="$HOME/.cargo/bin:/opt/homebrew/bin:$PATH"
# 앱 최소 버전에 맞춰 C 의존성(blake3 등)도 컴파일한다(Xcode는 이 값을 넘겨 준다)
export MACOSX_DEPLOYMENT_TARGET="${MACOSX_DEPLOYMENT_TARGET:-14.0}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
# CORE_TARGETS: 빌드할 대상(공백 구분). 기본은 둘 다(출시용 유니버설). CI는 시간을 줄이려 arm64만 만든다
read -r -a TARGETS <<< "${CORE_TARGETS:-aarch64-apple-darwin x86_64-apple-darwin}"
# CORE_PREBUILT=1: 앞 단계에서 이미 만든 코어를 그대로 쓴다(Xcode 스크립트 단계에서 cargo를 다시 돌리지 않게)

for target in "${TARGETS[@]}"; do
  [ -n "${CORE_PREBUILT:-}" ] && [ -f "$ROOT/core/target/universal/libhwpcore.a" ] && break
  (cd "$ROOT/core" && cargo build --release --target "$target" ${CARGO_QUIET:+-q} ${CARGO_LOCKED:+--locked})
done
OUT="$ROOT/core/target/universal"
mkdir -p "$OUT"
inputs=()
for target in "${TARGETS[@]}"; do inputs+=("$ROOT/core/target/$target/release/libhwpcore.a"); done
# 바뀐 게 있을 때만 다시 합친다(Xcode 증분 빌드가 매번 다시 링크하지 않게)
needs=0
[ -f "$OUT/libhwpcore.a" ] || needs=1
for input in "${inputs[@]}"; do [ "$input" -nt "$OUT/libhwpcore.a" ] && needs=1; done
[ -n "${CORE_PREBUILT:-}" ] && [ -f "$OUT/libhwpcore.a" ] && needs=0
if [ "$needs" = 1 ]; then
  lipo -create "${inputs[@]}" -output "$OUT/libhwpcore.a.tmp"
  mv "$OUT/libhwpcore.a.tmp" "$OUT/libhwpcore.a"
fi
archs="$(lipo -archs "$OUT/libhwpcore.a")"
for target in "${TARGETS[@]}"; do
  arch=${target%%-*}; [ "$arch" = aarch64 ] && arch=arm64
  case " $archs " in *" $arch "*) ;; *) echo "error: libhwpcore.a에 $arch 가 없어요 ($archs)" >&2; exit 1;; esac
done

# CORE_ONLY=1: 코어만 빌드(CI처럼 에디터 묶음을 나중에 만드는 경우)
if [ -z "${CORE_ONLY:-}" ] && [ ! -f "$ROOT/web/dist/studio/index.html" ]; then
  echo "error: 에디터 묶음이 없어요. 먼저 web/build.sh 를 실행하세요." >&2
  exit 1
fi
