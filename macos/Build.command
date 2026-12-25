#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 ]] || { echo "Use an Apple Silicon Mac in native mode."; exit 1; }
xcrun --find clang >/dev/null
export PATH="$HOME/.local/bin:$PATH"
export MACOSX_DEPLOYMENT_TARGET=14.4 KILIM_TELEMETRY=0
if ! command -v iyi >/dev/null || ! iyi --version | grep -q '^iyi 0\.22\.0 '; then
  echo "Install iyi 0.22.0 for macOS arm64 from the official release first."
  exit 1
fi
mkdir -p build
tmp="$(mktemp -d "$PWD/build/stage.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
app="$tmp/iytm_Test_1.0.3.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp macos/Info.plist "$app/Contents/"
cp macos/iytm.icns macos/PORT.txt LICENSE THIRD-PARTY.txt "$app/Contents/Resources/"
iyi build --release -Os -D release --no-debug iytm.iyi -o "$app/Contents/MacOS/iytm"
strip -x "$app/Contents/MacOS/iytm"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict --verbose=2 "$app"
plutil -lint "$app/Contents/Info.plist"
ditto -c -k --keepParent "$app" "$tmp/iytm_Test_1.0.3.zip"
if [[ -e build/iytm_Test_1.0.3.app ]]; then mv build/iytm_Test_1.0.3.app "build/iytm.previous.$(date +%s).app"; fi
mv "$app" build/
mv "$tmp/iytm_Test_1.0.3.zip" build/
du -sh build/iytm_Test_1.0.3.app
echo "Built $PWD/build/iytm_Test_1.0.3.app"
