#!/bin/bash
# Measure only a build containing the local fixture driver.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 ]] || { echo "Use an Apple Silicon Mac."; exit 1; }
app="${IYTM_APP:-$PWD/build/iytm_Test_1.0.3.app}"
if [[ -z "${IYTM_APP:-}" && ! -d "$app" ]]; then
  for candidate in "$PWD/../iytm_Test_1.0.3.app" /Applications/iytm_Test_1.0.3.app "$HOME/Applications/iytm_Test_1.0.3.app"; do
    if [[ -d "$candidate" ]]; then app="$candidate"; break; fi
  done
fi
exe="$app/Contents/MacOS/iytm"
[[ -x "$exe" ]] || { echo "Place the extracted test app beside the source folder or set IYTM_APP."; exit 1; }
codesign --verify --strict --verbose=2 "$app"
identity="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Contents/Info.plist")"
case "$identity" in
  org.iytm.community.macos.test103|org.iytm.community.macos.benchmark102) ;;
  *) echo "This app does not have the isolated benchmark identity."; exit 2 ;;
esac
unset IYTM_SHOTS IYTM_SOAK IYTM_SELFTEST IYTM_SELFTEST_RESTORE IYTM_MEM IYTM_FPS
unset IYTM_DEVICE_REFUSED IYTM_FAKE_NO_DEVICE IYTM_FAKE_DEVICE_LOST IYTM_FAKE_DEVICE_HANG IYTM_FAKE_DEVICE_MOVED
export KILIM_TELEMETRY=0 IYTM_BENCH_BODY="$PWD/dev/fixtures/bench.webm"
test -s "$IYTM_BENCH_BODY"
work="$(mktemp -d "${TMPDIR:-/tmp}/iytmbench.XXXXXXXX")"
echo "Results in $work"
echo "Close other players. Keep the test window visible except during automatic minimisation."
echo "The playback and verification cases play a quiet synthetic tone."
for scenario in "${@:-verify}"; do
  case "$scenario" in idle|mini|list|play|verify) ;; *) exit 2 ;; esac
  run="$(mktemp -d "$work/$scenario.XXXXXXXX")"
  export IYTM_BENCH="$scenario" IYTM_DATA="$run/library.json" IYTM_MUSIC="$run/Music"
  mkdir -p "$IYTM_MUSIC"
  echo "Running $scenario"
  "$exe" 2>&1 | tee "$run/log.txt"
  if [[ "$scenario" == verify ]]; then
    grep -q "Local verification step 9 passed true" "$run/log.txt"
  else
    grep '^bench,' "$run/log.txt" >"$run/metrics.csv"
    awk -f macos/summary.awk "$run/metrics.csv" | tee "$run/summary.txt"
  fi
done
echo "Completed. Results in $work"
