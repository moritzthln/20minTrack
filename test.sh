#!/usr/bin/env bash
# Runs the test suite on the SAME toolchain build.sh uses (keep the
# toolchain block below identical to the one in build.sh).
set -euo pipefail
cd "$(dirname "$0")"

if [ -z "${DEVELOPER_DIR:-}" ] && [ -d /Applications/Xcode.app/Contents/Developer ] \
   && [ ! -x "$(xcode-select -p 2>/dev/null)/usr/bin/xcodebuild" ]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

swift run -q TwentyTrackTestRunner
