#!/usr/bin/env bash
# Lists this run's processes that are still alive.
# Usage: legs.sh <run folder> [<pass name>]
# leg.sh records each pass in <run folder>/out/<name>.pids: its own pid and its
# child's process group. Listed: both, and everything started below them. A
# helper that left the group after its parent died cannot be found this way.
# Prints "pid elapsed %cpu program" per process, or LEGS: NONE.
set -u
fail() { echo "LEGS: ERROR ($*)"; exit 2; }
[ "$#" -ge 1 ] && [ -d "$1" ] || fail "no such run folder"
wrappers=" "; groups=" "
for f in "$1/out/"*.pids; do
  [ -e "$f" ] || continue
  if [ -n "${2:-}" ] && [ "$(basename "$f" .pids)" != "$2" ]; then continue; fi
  if ! read -r w g started 2>/dev/null < "$f"; then [ ! -e "$f" ] && continue; fail "cannot read $f"; fi  # gone: that pass just ended
  case "$w$g" in ""|*[!0-9]*) fail "bad record $f" ;; esac
  # The number may belong to someone else by now: then the start time differs.
  now=""; [ -z "$g" ] || now=$(LC_ALL=C ps -o lstart= -p "$g" | tr -s ' ' | sed 's/ $//')
  if [ -n "$now" ] && [ "$now" != "$(printf '%s' "$started" | tr -s ' ' | sed 's/ $//')" ]; then g=""; fi
  wrappers="$wrappers$w "; [ -z "$g" ] || groups="$groups$g "
done
snap=$(ps -wwAo pid=,ppid=,pgid=,etime=,%cpu=,command=) && [ -n "$snap" ] || fail "ps failed"
out=$(printf '%s\n' "$snap" | WRAPPERS="$wrappers" GROUPS_="$groups" awk '
  BEGIN { w = ENVIRON["WRAPPERS"]; g = ENVIRON["GROUPS_"] }
  { pid = $1; up[pid] = $2; row[pid] = $1 " " $4 " " $5 " " $6; order[++k] = pid
    if (index(w, " " pid " ") && index($0, "leg.sh")) hit[pid] = 1
    if (index(g, " " $3 " ")) hit[pid] = 1 }
  END {
    do { more = 0; for (i = 1; i <= k; i++) { p = order[i]; if (!hit[p] && hit[up[p]]) { hit[p] = 1; more = 1 } } } while (more)
    for (i = 1; i <= k; i++) if (hit[order[i]]) print row[order[i]]
  }') || fail "awk failed"
if [ -n "$out" ]; then printf '%s\n' "$out"; exit 1; fi
echo "LEGS: NONE"
