#!/bin/bash
# Builds "PST Librarian.app" into ./build — run with:  bash build.sh
set -euo pipefail
cd "$(dirname "$0")"

if ! xcrun --find swiftc >/dev/null 2>&1; then
  echo "Apple's developer tools aren't installed yet."
  echo "Run this, click Install, then run 'bash build.sh' again:"
  echo "    xcode-select --install"
  exit 1
fi

ARCH="$(uname -m)"
APP="build/PST Librarian.app"
SDK="$(xcrun --show-sdk-path --sdk macosx)"

echo "Building for ${ARCH}..."
rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

xcrun swiftc -O -parse-as-library \
  -target "$ARCH-apple-macos13.0" \
  -sdk "$SDK" \
  Sources/*.swift \
  -o "$APP/Contents/MacOS/PSTLibrarian"

cp Info.plist "$APP/Contents/Info.plist"

# App icon from Resources/AppIcon.png (1024×1024)
ICONSET="build/AppIcon.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  sips -z $size $size Resources/AppIcon.png --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z $double $double Resources/AppIcon.png --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$ICONSET"

# Ad-hoc signature so macOS will run it locally (no Apple account needed)
codesign --force --sign - "$APP" >/dev/null

echo ""
echo "Done:  $(pwd)/$APP"
echo "Opening it now. You can drag it into Applications if you like."
open "$APP"
