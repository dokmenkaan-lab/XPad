#!/usr/bin/env bash
set -euo pipefail

ARCHIVE="${1:?Usage: package_ipa.sh <XPad.xcarchive> <output.ipa>}"
OUT_IPA="${2:?Usage: package_ipa.sh <XPad.xcarchive> <output.ipa>}"
OG_CORE_DIR="Vendor/Cores/OriginalXbox"
X360_CORE_DIR="Vendor/Cores/Xbox360"

APP_SRC="$ARCHIVE/Products/Applications/XPad.app"
[ -d "$APP_SRC" ] || { echo "Missing $APP_SRC" >&2; exit 1; }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$WORK/Payload"
cp -a "$APP_SRC" "$WORK/Payload/XPad.app"
APP="$WORK/Payload/XPad.app"
mkdir -p "$APP/Frameworks"

# Embed Original Xbox runtime core (xemu + slirp + MoltenVK)
for item in libxemu-ios-core.dylib libslirp.0.dylib MoltenVK.framework; do
  if [[ -e "$OG_CORE_DIR/$item" ]]; then
    rm -rf "$APP/Frameworks/$item"
    cp -a "$OG_CORE_DIR/$item" "$APP/Frameworks/$item"
    echo "[embed] $item"
  else
    echo "[warn] Missing $OG_CORE_DIR/$item (Original Xbox core will be absent)"
  fi
done

# Embed Xbox 360 runtime core (XeniOS ARM64 + Metal)
if [[ -f "$X360_CORE_DIR/libxpad-xenia-core.dylib" ]]; then
  rm -f "$APP/Frameworks/libxpad-xenia-core.dylib"
  cp -f "$X360_CORE_DIR/libxpad-xenia-core.dylib" "$APP/Frameworks/libxpad-xenia-core.dylib"
  echo "[embed] libxpad-xenia-core.dylib"
else
  echo "[warn] Missing $X360_CORE_DIR/libxpad-xenia-core.dylib (Xbox 360 core will be absent)"
fi

# Thin any fat binaries to arm64 & fakesign all dylibs / frameworks
find "$APP/Frameworks" -maxdepth 1 -name '*.dylib' | while read -r dylib; do
  if lipo -info "$dylib" 2>/dev/null | grep -q "Architectures in the fat file"; then
    lipo -thin arm64 "$dylib" -output "$dylib"
  fi
  chmod 755 "$dylib"
  ldid -S "$dylib"
done

find "$APP/Frameworks" -maxdepth 1 -type d -name '*.framework' | while read -r fw; do
  bin="$fw/$(basename "${fw%.framework}")"
  if [ -f "$bin" ] && lipo -info "$bin" 2>/dev/null | grep -q "Architectures in the fat file"; then
    lipo -thin arm64 "$bin" -output "$bin"
  fi
  ldid -S "$fw"
done

# Fakesign app extensions & their embedded frameworks
find "$APP" -type d \( -path '*/PlugIns/*.appex' -o -path '*/Extensions/*.appex' \) | while read -r appex; do
  find "$appex/Frameworks" -maxdepth 1 -type d -name '*.framework' 2>/dev/null | while read -r fw; do
    ldid -S "$fw"
  done
  ldid -S "$appex"
done

ENT="$WORK/entitlements.plist"
cat > "$ENT" << 'EOL'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>get-task-allow</key>
	<true/>
	<key>com.apple.developer.kernel.increased-memory-limit</key>
	<true/>
	<key>com.apple.developer.kernel.extended-virtual-addressing</key>
	<true/>
</dict>
</plist>
EOL

ldid -S"$ENT" -Icom.xpad.app "$APP/XPad"

OUT_ABS="$(cd "$(dirname "$OUT_IPA")" 2>/dev/null && pwd || pwd)/$(basename "$OUT_IPA")"
(cd "$WORK" && zip -qry "$OUT_ABS" Payload -x "._*" -x ".DS_Store" -x "__MACOSX")
echo "Packaged $OUT_ABS ($(wc -c < "$OUT_ABS" | tr -d ' ') bytes)"
