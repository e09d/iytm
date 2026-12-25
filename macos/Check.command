#!/bin/bash
# Tests the built application without changing the normal music library.
set -euo pipefail
cd "$(dirname "$0")/.."
app="${IYTM_APP:-$PWD/build/iytm_Test_1.0.3.app}"
exe="$app/Contents/MacOS/iytm"
[[ -x "$exe" ]] || { echo "Build the application first or set IYTM_APP to the app path."; exit 1; }
[[ "$(uname -m)" == arm64 ]] || { echo "This build requires Apple Silicon."; exit 1; }
codesign --verify --strict --verbose=2 "$app"
work="$(mktemp -d "${TMPDIR:-/tmp}/iytm.XXXXXXXX")"
echo "Test folder $work"
unset IYTM_BENCH IYTM_BENCH_BODY IYTM_SHOTS IYTM_SELFTEST IYTM_SELFTEST_RESTORE IYTM_SOAK IYTM_FAKE_NO_DEVICE IYTM_FAKE_DEVICE_LOST IYTM_FAKE_DEVICE_HANG IYTM_FAKE_DEVICE_MOVED
export IYTM_DATA="$work/library.json" IYTM_MUSIC="$work/Music" KILIM_TELEMETRY=0
mkdir -p "$IYTM_MUSIC"
case "${1:-offline}" in
  offline)
    export IYTM_SHOTS="$work/shots"
    "$exe" 2>&1 | tee "$work/offline.log"
    for theme in light dark; do
      for page in home playlist liked settings lyrics; do
        test -s "$IYTM_SHOTS/$theme-$page.bmp"
      done
    done
    for panel in closed open; do test -s "$IYTM_SHOTS/island-$panel.bmp"; done
    echo "All twelve views rendered. Inspect them in $IYTM_SHOTS."
    ;;
  live)
    echo "This test searches YouTube Music, plays audio and tests the queue, remote commands and library restore."
    IYTM_SELFTEST="$work/music.bmp" "$exe" 2>&1 | tee "$work/live.log"
    IYTM_SELFTEST_RESTORE=1 "$exe" 2>&1 | tee "$work/restore.log"
    ;;
  measure)
    minutes="${2:-3}"
    [[ "$minutes" =~ ^[1-9][0-9]*$ ]] || exit 2
    export IYTM_MEM=1 IYTM_SOAK="$minutes"
    echo "Starting radio playback for $minutes minutes. Only count samples during audible playback."
    "$exe" > "$work/playback.log" 2>&1 &
    pid=$!
    trap 'kill "$pid" 2>/dev/null || true' INT TERM
    echo 'elapsed_seconds,rss_KiB,cpu_percent' > "$work/samples.csv"
    start=$SECONDS
    while kill -0 "$pid" 2>/dev/null; do
      LC_ALL=C ps -p "$pid" -o rss= -o %cpu= | awk -v t="$((SECONDS-start))" 'NF==2 {print t "," $1 "," $2}' >> "$work/samples.csv" || break
      sleep 5
    done
    wait "$pid" || { tail -20 "$work/playback.log"; exit 1; }
    grep -q 'soak ok' "$work/playback.log"
    awk -F, 'NR>1 && $1>=30 {n++; rss+=$2; cpu+=$3; if($2>peak)peak=$2} END {if(!n)exit 1;printf "Average RSS %.1f MiB, peak %.1f MiB, average CPU %.2f%% of one core\n",rss/n/1024,peak/1024,cpu/n}' "$work/samples.csv"
    echo "These are process samples during the radio and navigation test. See $work/samples.csv."
    ;;
  *) echo "Choose offline, live or measure."; exit 2 ;;
esac
