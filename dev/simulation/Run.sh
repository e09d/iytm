#!/bin/bash
# Simulate the Apple Audio Queue ABI for the offline engine tests on Linux.
# The mock and its link flags never participate in the Mac application.
set -euo pipefail
cd "$(dirname "$0")/../.."
[[ "$(uname -s)" == Linux ]] || exit 2
work="$(mktemp -d "${TMPDIR:-/tmp}/iytmaudio.XXXXXXXX")"
trap 'rm -rf "$work"' EXIT
cp -R iytm dev vendor iyi.mod iyi.sum "$work/"
cd "$work"
export IYTM_WEBM="$work/dev/fixtures/tone.webm" KILIM_TELEMETRY=0
unset IYTM_DEVICE_REFUSED IYTM_FAKE_NO_DEVICE IYTM_FAKE_DEVICE_LOST IYTM_FAKE_DEVICE_HANG IYTM_FAKE_DEVICE_MOVED
gcc -fPIC -c -O2 dev/simulation/queue.c -o mock.o
sed -i '/@\[Link(framework:/d' iytm/audio/core_audio.iyi
for c in reply fade tone device loudness outage; do
  iyi build --link-flags "$work/mock.o" "dev/${c}_check.iyi" -o "$work/$c"
done
./reply
./tone
./fade
IYTM_FAKE_NO_DEVICE=1000 ./loudness
IYTM_FAKE_NO_DEVICE=1000 ./outage
IYTM_FAKE_DEVICE_LOST=1 ./device
IYTM_FAKE_DEVICE_MOVED=1 ./device
IYTM_DEVICE_REFUSED=1 ./device
IYTM_FAKE_NO_DEVICE=2 ./device
IYTM_FAKE_DEVICE_HANG=4000 ./device
