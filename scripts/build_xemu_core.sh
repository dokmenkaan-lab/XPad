#!/usr/bin/env bash
set -euo pipefail

# Optional contributor script to build libxemu-ios-core.dylib from source via DukeX.
# Requires a checkout path WITHOUT spaces or colons, VCPKG_ROOT (arm64-ios), and MOLTENVK_ROOT.
DUKEX_REF="${1:-v1.0.2}"
SRC_DIR="${2:-build-src/DukeX}"
OUT_DIR="${3:-Vendor/Cores/OriginalXbox}"

if [[ ! -d "$SRC_DIR/.git" ]]; then
  mkdir -p "$(dirname "$SRC_DIR")"
  git clone --depth 1 --branch "$DUKEX_REF" https://github.com/MaftyManicEMU/DukeX.git "$SRC_DIR"
fi

pushd "$SRC_DIR" >/dev/null
chmod +x ios/scripts/build-core-ios.sh
./ios/scripts/build-core-ios.sh
popd >/dev/null

mkdir -p "$OUT_DIR"
cp -f "$SRC_DIR/build-ios-arm64/libxemu-ios-core.dylib" "$OUT_DIR/"
cp -f "$SRC_DIR/build-ios-arm64/subprojects/slirp/libslirp.0.dylib" "$OUT_DIR/"
if [[ -n "${MOLTENVK_FRAMEWORK:-}" && -d "$MOLTENVK_FRAMEWORK" ]]; then
  rm -rf "$OUT_DIR/MoltenVK.framework"
  cp -a "$MOLTENVK_FRAMEWORK" "$OUT_DIR/MoltenVK.framework"
fi
echo "[done] Built Original Xbox core into $OUT_DIR"
