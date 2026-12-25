# Ignore the first minute. CPU is total user and system time for one core.
BEGIN { FS = "," }
$1 == "bench" && $3 + 0 > 12 {
  if ($12 != "true" || $4 <= 0 || $7 <= 0 || $3 != n + 13) bad = 1
  n++
  wall += $4
  cpu += $5
  mb[n] = $7 / 1000000
  for (j = n; j > 1 && mb[j] < mb[j-1]; j--) {
    t = mb[j]; mb[j] = mb[j-1]; mb[j-1] = t
  }
  if ($8 > peak) peak = $8
  recordings += $9
  if ($2 == "play" && $10 <= previous) bad = 1
  previous = $10
  scenario = $2
}
END {
  if (bad || n != 60 || wall <= 0) { print "Invalid or interrupted run"; exit 1 }
  printf "%s    CPU %.3f%%    median footprint %.2f MB    peak %.2f MB    recordings %d\n", scenario, cpu / (10 * wall), (mb[30] + mb[31])/2, peak / 1000000, recordings
}
