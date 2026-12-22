#!/usr/bin/env bash
# Lists this run's processes that are still alive.
# Usage: legs.sh <run folder> [<pass name>]
# A leg's command line names the run folder, whose random suffix is unique.
# With a pass name, lists only that pass (its files are <run folder>/out/<name>.*).
# Prints "pid elapsed %cpu program" per process, or LEGS: NONE.
set -u
[ "$#" -ge 1 ] && [ -n "$1" ] || { echo "LEGS: ERROR (no run folder named)"; exit 2; }
needle="$1"; [ -z "${2:-}" ] || needle="$1/out/$2."
snap=$(ps -wwAo pid=,ppid=,etime=,%cpu=,command=) || { echo "LEGS: ERROR (ps failed)"; exit 2; }
out=$(printf '%s\n' "$snap" | NEEDLE="$needle" awk -v me="$$" '
  BEGIN { d = ENVIRON["NEEDLE"] }
  $1 ~ /^[0-9]+$/ && $2 ~ /^[0-9]+$/ && $3 ~ /:/ { pid = $1; up[pid] = $2; row[pid] = $1 " " $3 " " $4 " " $5; order[++k] = pid }
  index($0, d) { hit[pid] = 1 }
  END {
    for (p = me; p in up && p > 1; p = up[p]) mine[p] = 1
    for (i = 1; i <= k; i++) { p = order[i]; if (hit[p] && !(p in mine) && up[p] != me) print row[p] }
  }')
if [ -n "$out" ]; then printf '%s\n' "$out"; exit 1; fi
echo "LEGS: NONE"
