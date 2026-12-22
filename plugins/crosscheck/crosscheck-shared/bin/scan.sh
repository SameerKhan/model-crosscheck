#!/usr/bin/env bash
# Secret scan for every file that will leave the machine. Fails closed.
# Usage: scan.sh <file> [<file> ...]
# Prints only file:line:pattern-N, never the matched text. Last line is
# SCAN: CLEAN (exit 0), SCAN: HIT (exit 1) or SCAN: ERROR (exit 2).
set -u
patterns="${CROSSCHECK_PATTERNS:-$(cd "$(dirname "$0")/.." && pwd)/secret-patterns.txt}"
stop() { echo "scan-error: $*"; echo "SCAN: ERROR"; exit 2; }
[ "$#" -gt 0 ] || stop "no files named"
[ -r "$patterns" ] && [ -s "$patterns" ] || stop "pattern file missing, unreadable or empty"
for f in "$@"; do
  [ -f "$f" ] && [ -r "$f" ] || stop "cannot read $f"
  [ -s "$f" ] || stop "$f is empty"
done
n=0; loaded=0; hit=0
while IFS= read -r pat || [ -n "$pat" ]; do
  n=$((n + 1))
  case "$pat" in *[![:space:]]*) ;; *) continue ;; esac
  loaded=$((loaded + 1))
  for f in "$@"; do
    lines=$(LC_ALL=C grep -n -a -E -i -e "$pat" -- "$f" | LC_ALL=C cut -d: -f1; exit "${PIPESTATUS[0]}"); rc=$?
    if [ "$rc" -eq 0 ]; then
      hit=1
      printf '%s\n' "$lines" | while IFS= read -r ln; do echo "$f:$ln:pattern-$n"; done
    elif [ "$rc" -ne 1 ]; then
      stop "pattern $n failed on $f"
    fi
  done
done < "$patterns"
[ "$loaded" -gt 0 ] || stop "no patterns loaded"
if [ "$hit" -ne 0 ]; then echo "SCAN: HIT"; exit 1; fi
echo "SCAN: CLEAN ($loaded patterns, $# files)"
