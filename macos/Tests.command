#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH" KILIM_TELEMETRY=0
work="$(mktemp -d "${TMPDIR:-/tmp}/iytmtests.XXXXXXXX")"
trap 'rm -rf "$work"' EXIT
export IYTM_WEBM="$PWD/dev/fixtures/tone.webm"
mkdir -p "$work/fixtures"
cp dev/fixtures/*.jpg* "$work/fixtures/"
export IYTM_JPEGS="$(printf '%s;' "$work"/fixtures/*.jpg)"
export IYTM_DATA="$work/library.json" IYTM_DIR="$work/covers"
case "${1:-offline}" in
  offline)
    for check in disk lock library backup webm celt net jpeg cover look damage activity reply; do
      iyi run "dev/${check}_check.iyi"
    done
    IYTM_DEVICE_REFUSED=1 iyi run dev/device_check.iyi
    IYTM_FAKE_NO_DEVICE=1000 iyi run dev/loudness_check.iyi
    IYTM_FAKE_NO_DEVICE=1000 iyi run dev/outage_check.iyi
    ;;
  audio)
    echo "You will hear a quiet test tone."
    iyi run dev/tone_check.iyi
    iyi run dev/fade_check.iyi
    IYTM_FAKE_DEVICE_MOVED=1 iyi run dev/device_check.iyi
    IYTM_FAKE_DEVICE_LOST=1 iyi run dev/device_check.iyi
    ;;
  online)
    iyi run dev/search_check.iyi
    iyi run dev/stream_check.iyi
    ;;
  *) echo "Choose offline, audio or online."; exit 2 ;;
esac
