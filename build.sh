#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

# SwiftUI on the macOS 27 SDK needs a compiler plugin that only Xcode
# ships (the Command Line Tools 27 lack it). Use Xcode when the Command
# Line Tools are selected; a preset DEVELOPER_DIR always wins.
if [ -z "${DEVELOPER_DIR:-}" ] && [ -d /Applications/Xcode.app/Contents/Developer ] \
   && [ ! -x "$(xcode-select -p 2>/dev/null)/usr/bin/xcodebuild" ]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

# Universal binary: each slice is built by triple and lipo'd together,
# which works with Xcode and with the Command Line Tools. Each slice gets
# its own scratch path: sharing one .build between triples makes SwiftPM
# reuse the other triple's cached build description ("command … not
# registered").
slice_args() {
  echo -c release --triple "$1-apple-macosx13.0" --scratch-path ".build/slice-$1"
}
build_slice() {
  local arch="$1" log
  log="$(mktemp)"
  # shellcheck disable=SC2046
  if ! swift build $(slice_args "$arch") > "$log" 2>&1; then
    grep -v "xcrun" "$log" >&2
    if grep -q "SwiftUIMacros" "$log"; then
      echo "✗ This toolchain cannot build SwiftUI for the current macOS SDK." >&2
      echo "  Install Xcode from the App Store, open it once, then run this again." >&2
    fi
    echo "✗ $arch build failed" >&2
    exit 1
  fi
  rm -f "$log"
}
echo "▸ Building universal release binary (arm64 + x86_64 slices)…"
build_slice arm64
build_slice x86_64

APP="dist/20minTrack.app"
rm -rf dist
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# Ask SwiftPM where the products are: the path differs between its build
# systems (Swift 6.4 moved it).
# shellcheck disable=SC2046
lipo -create "$(swift build $(slice_args arm64) --show-bin-path)/TwentyTrackApp" \
     "$(swift build $(slice_args x86_64) --show-bin-path)/TwentyTrackApp" \
     -output "$APP/Contents/MacOS/TwentyTrackApp"
# Drop debug symbols: they embed absolute build paths (incl. the
# builder's home directory) and aren't needed in a release binary.
strip -S -x "$APP/Contents/MacOS/TwentyTrackApp"
cp Resources/Info.plist "$APP/Contents/Info.plist"

if [ ! -f Resources/AppIcon.icns ]; then
  echo "▸ Generating app icon…"
  swift Scripts/generate_icon.swift dist/AppIcon.iconset
  iconutil -c icns dist/AppIcon.iconset -o Resources/AppIcon.icns
fi
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

echo "▸ Code signing (ad-hoc)…"
codesign --force --deep -s - "$APP"

# NO_INSTALL=1 (CI / packaging): build dist/ only, leave the running app alone.
if [ "${NO_INSTALL:-0}" = "1" ]; then
  echo "✓ Built: $APP"
  exit 0
fi

echo "▸ Installing…"
pkill -x TwentyTrackApp 2>/dev/null || true
TARGET="/Applications/20minTrack.app"
if [ ! -w /Applications ]; then
  TARGET="$HOME/Applications/20minTrack.app"
  mkdir -p "$HOME/Applications"
fi
rm -rf "$TARGET"
ditto "$APP" "$TARGET"
echo "✓ Installed: $TARGET"
