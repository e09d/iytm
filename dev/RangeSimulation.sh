#!/bin/bash
# Run the real range scheduler in a disposable project with no network calls.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d "${TMPDIR:-/tmp}/iytmranges.XXXXXXXX")"
trap 'rm -rf "$tmp"' EXIT
cp -R iytm vendor iyi.mod iyi.sum "$tmp/"
cd "$tmp"
sed 's/^def get_range(/def remote_range(/' iytm/stream.iyi >stream.tmp
mv stream.tmp iytm/stream.iyi
cat >>iytm/stream.iyi <<'IYI'

def get_range(lines : Lines, url : String, headers : Hash(String, String), from : Int64, upto : Int64) : Part
  sleep (from % 5 + 1).to_i
  Part.new("x" * (upto - from + 1).to_i, 12345678_i64, "")
end

pub def ranges_test : Int32
  got = Got.new
  lines = Lines.new
  size = 0
  [true, false].each do |fail|
    error = fetch_missing(lines, "fixture", {} of String => String, got, fail) do |prefix, total|
      size = prefix.size
      nil
    end
    return 1 if fail && (error.empty? || got.complete? || got.ready != 2)
    return 2 if !fail && (!error.empty? || !got.complete? || !got.right_size?)
  end
  puts "range check ok, #{got.size} parts, #{got.total} bytes, retry completed"
  0
end
IYI
cat >ranges.iyi <<'IYI'
module ranges
import iytm/stream::{ranges_test}
exit ranges_test
IYI
export KILIM_TELEMETRY=0
iyi run --no-color ranges.iyi
