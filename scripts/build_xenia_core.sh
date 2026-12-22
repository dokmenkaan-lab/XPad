#!/usr/bin/env bash
set -euo pipefail

# Clones xenios-jp/XeniOS, compiles the host shader tool & libxpad-xenia-core.dylib,
# and stages the result into Vendor/Cores/Xbox360/libxpad-xenia-core.dylib.
XENIOS_REF="${1:-xenios}"
IOS_MIN="${2:-17.4}"
OUT_DIR="${3:-Vendor/Cores/Xbox360}"
SRC_DIR="${4:-xenios-src}"
HOST_TOOL_DIR="${5:-host-tool}"

mkdir -p "$OUT_DIR"

if [[ -f "$OUT_DIR/libxpad-xenia-core.dylib" ]]; then
  echo "[skip] Xbox 360 core already staged at $OUT_DIR/libxpad-xenia-core.dylib"
  exit 0
fi

if [[ ! -d "$SRC_DIR/.git" ]]; then
  echo "[xenia] Cloning xenios-jp/XeniOS ($XENIOS_REF)..."
  git clone --depth 1 --branch "$XENIOS_REF" https://github.com/xenios-jp/XeniOS.git "$SRC_DIR"
fi

REPO_ROOT="$PWD"
echo "[xenia] Checking out required submodules..."
pushd "$SRC_DIR" >/dev/null
MODULES=()
while IFS= read -r path; do
  case "$path" in
    third_party/DirectXShaderCompiler|third_party/mesa) continue ;;
  esac
  MODULES+=("$path")
done < <(git config -f .gitmodules --get-regexp '\.path$' | cut -d' ' -f2-)
JOBS="$(sysctl -n hw.ncpu 2>/dev/null || echo 4)"
git submodule update --init --depth=1 -j"$JOBS" -- "${MODULES[@]}"
git submodule update --init --recursive --depth=1 -j"$JOBS" -- third_party/wxWidgets

if [[ -d "$REPO_ROOT/.slang-cache" && ! -d ".slang" ]]; then
  cp -a "$REPO_ROOT/.slang-cache" ".slang"
fi

SLANGC_BIN="$(find .slang -type f -name slangc -perm -u+x -print -quit 2>/dev/null || true)"
if [[ -z "$SLANGC_BIN" ]] || ! "$SLANGC_BIN" -v >/dev/null 2>&1; then
  rm -rf ".slang" "$REPO_ROOT/.slang-cache"
  echo "[xenia] Downloading Slang shader compiler..."
  ./xenia-build.py slang
fi

if [[ -d ".slang" && ! -d "$REPO_ROOT/.slang-cache" ]]; then
  cp -a ".slang" "$REPO_ROOT/.slang-cache"
fi

./xenia-build.py fetchdata || true
popd >/dev/null

echo "[xenia] Patching XeniOS with XPad bridge..."
python3 scripts/patch_xenios_core.py "$SRC_DIR" "CoreBridge/Xenia360" "$IOS_MIN"

# Build host xenia-shader-cc tool (cached across CI runs; verify runnable on current host arch)
mkdir -p "$HOST_TOOL_DIR"
SHADER_CC="$PWD/$HOST_TOOL_DIR/xenia-shader-cc"
if [[ ! -x "$SHADER_CC" ]] || ! "$SHADER_CC" --help >/dev/null 2>&1; then
  rm -f "$SHADER_CC"
  echo "[xenia] Building host xenia-shader-cc..."
  cmake -S "$SRC_DIR" -B "$SRC_DIR/build-host" -G Ninja -DCMAKE_BUILD_TYPE=Release
  cmake --build "$SRC_DIR/build-host" --target xenia-shader-cc -j"$JOBS"
  BUILT_CC="$(find "$SRC_DIR/build-host" -type f -name xenia-shader-cc -perm -u+x -print -quit)"
  if [[ -z "$BUILT_CC" ]]; then
    echo "[FAIL] xenia-shader-cc was not produced" >&2
    exit 1
  fi
  cp "$BUILT_CC" "$SHADER_CC"
fi

echo "[xenia] Configuring iOS arm64 core dylib (min iOS $IOS_MIN)..."
cmake -S "$SRC_DIR" -B "$SRC_DIR/build-ios-xpad" -G "Ninja Multi-Config" \
  -DCMAKE_SYSTEM_NAME=iOS \
  -DCMAKE_OSX_SYSROOT=iphoneos \
  -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_OSX_DEPLOYMENT_TARGET="$IOS_MIN" \
  -DCMAKE_CONFIGURATION_TYPES=Release \
  -DXPAD_BUILD_CORE_DYLIB=ON \
  -DXENIA_BUILD_IOS_TRACE_APP=OFF \
  -DXENIA_BUILD_TESTS=OFF \
  -DXENIA_BUILD_MISC=OFF \
  -DXENIA_IOS_HOST_SHADER_COMPILER="$SHADER_CC"

echo "[xenia] Building xpad-xenia-core..."
cmake --build "$SRC_DIR/build-ios-xpad" --config Release --target xpad-xenia-core -j"$JOBS"

BUILT_DYLIB="$(find "$SRC_DIR/build-ios-xpad" -type f -name 'libxpad-xenia-core.dylib' -print -quit)"
if [[ -z "$BUILT_DYLIB" ]]; then
  echo "[FAIL] libxpad-xenia-core.dylib not found after build" >&2
  exit 1
fi

cp -f "$BUILT_DYLIB" "$OUT_DIR/libxpad-xenia-core.dylib"
echo "[done] Staged $OUT_DIR/libxpad-xenia-core.dylib ($(wc -c < "$OUT_DIR/libxpad-xenia-core.dylib" | tr -d ' ') bytes)"
