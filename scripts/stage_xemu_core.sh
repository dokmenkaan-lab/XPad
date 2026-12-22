#!/usr/bin/env bash
set -euo pipefail

# Stages the Original Xbox core (libxemu-ios-core.dylib, libslirp.0.dylib, MoltenVK.framework)
# from the pinned MaftyManicEMU/DukeX release IPA into Vendor/Cores/OriginalXbox/.
DUKEX_TAG="${1:-v1.0.2}"
OUT_DIR="${2:-Vendor/Cores/OriginalXbox}"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

mkdir -p "$OUT_DIR"

if [[ -f "$OUT_DIR/libxemu-ios-core.dylib" && -f "$OUT_DIR/libslirp.0.dylib" && -d "$OUT_DIR/MoltenVK.framework" ]]; then
  echo "[skip] Original Xbox core already staged at $OUT_DIR"
  exit 0
fi

ASSET_URL="https://github.com/MaftyManicEMU/DukeX/releases/download/${DUKEX_TAG}/DukeX.${DUKEX_TAG}.ipa"
echo "[xemu] Downloading $ASSET_URL..."
curl -fL --retry 3 --retry-delay 5 -o "$TMP_DIR/DukeX.ipa" "$ASSET_URL"

echo "[xemu] Inspecting DukeX.ipa layout..."
unzip -q -o "$TMP_DIR/DukeX.ipa" -d "$TMP_DIR/extracted"

FW_DIR="$(find "$TMP_DIR/extracted/Payload" -maxdepth 3 -type d -name 'Frameworks' | head -n 1)"
if [[ -z "$FW_DIR" || ! -d "$FW_DIR" ]]; then
  echo "[FAIL] Could not find Payload/*.app/Frameworks inside DukeX.ipa" >&2
  find "$TMP_DIR/extracted" -maxdepth 4 >&2
  exit 1
fi

for item in libxemu-ios-core.dylib libslirp.0.dylib MoltenVK.framework; do
  if [[ ! -e "$FW_DIR/$item" ]]; then
    echo "[FAIL] Missing $item inside $FW_DIR" >&2
    ls -la "$FW_DIR" >&2
    exit 1
  fi
  rm -rf "$OUT_DIR/$item"
  cp -a "$FW_DIR/$item" "$OUT_DIR/$item"
  echo "[ok] Staged $OUT_DIR/$item"
done

# Verify arm64 Mach-O signatures
for dylib in "$OUT_DIR/libxemu-ios-core.dylib" "$OUT_DIR/libslirp.0.dylib" "$OUT_DIR/MoltenVK.framework/MoltenVK"; do
  if command -v file >/dev/null 2>&1; then
    INFO="$(file "$dylib")"
    echo "[check] $INFO"
    if [[ "$INFO" != *"arm64"* ]]; then
      echo "[FAIL] $dylib is not arm64" >&2
      exit 1
    fi
  fi
done
echo "[done] Original Xbox core staged successfully."
