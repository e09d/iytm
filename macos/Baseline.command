#!/bin/bash
# Instrument only a temporary copy of the supplied original.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 ]] || exit 1
src="${1:?Supply the original 1.0.2 source directory}"
shift
test -f "$src/iytm.iyi"
grep -q 'VERSION = "1.0.2"' "$src/iytm/version.iyi"
work="$(mktemp -d "${TMPDIR:-/tmp}/iytmbase.XXXXXXXX")"
echo "Creating an instrumented baseline under $work"
cp -R "$src" "$work/base"
cd "$work/base"
patch -p0 <"$root/macos/Baseline.patch"
cp "$root/iytm/bench.iyi" iytm/
app="$work/iytm_Benchmark_1.0.2.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp macos/Info.plist "$app/Contents/"
cp macos/iytm.icns macos/PORT.txt LICENSE THIRD-PARTY.txt "$app/Contents/Resources/"
/usr/libexec/PlistBuddy -c 'Set :CFBundleIdentifier org.iytm.community.macos.benchmark102' "$app/Contents/Info.plist"
export PATH="$HOME/.local/bin:$PATH" MACOSX_DEPLOYMENT_TARGET=14.4 KILIM_TELEMETRY=0
iyi --version | grep -q '^iyi 0\.22\.0 '
iyi build --release -Os -D release --no-debug iytm.iyi -o "$app/Contents/MacOS/iytm"
strip -x "$app/Contents/MacOS/iytm"
codesign --force --sign - --timestamp=none "$app"
export IYTM_APP="$app"
echo "For future runs set IYTM_APP to $app"
bash "$root/macos/Measure.command" "${@:-idle}"
