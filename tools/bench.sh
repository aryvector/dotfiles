#!/usr/bin/env bash
# CPU (share of one core) and resident memory of a process. usage: bench.sh <pid> [seconds]
set -euo pipefail
pid=$1 secs=${2:-60}
ticks() { sed 's/.*) //' "/proc/$pid/stat" | awk '{print $12 + $13}'; }
a=$(ticks); sleep "$secs"; b=$(ticks)
awk -v t=$((b - a)) -v hz="$(getconf CLK_TCK)" -v s="$secs" 'BEGIN { printf "cpu %.2f %% of one core over %d s\n", 100 * t / hz / s, s }'
awk '/^VmRSS/ { printf "memory %.0f MB\n", $2 / 1024 }' "/proc/$pid/status"
