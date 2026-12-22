#!/usr/bin/env bash
# Joins prompt parts, in order, into <run folder>/<pass>.prompt.md and scans it.
# Usage: join.sh <run folder> <pass> <part> [<part> ...]
# A part is a file in the run folder, or an absolute path. Put "@" before a
# part that is material under review: material may contain the text "<FILL:",
# an instruction part may not (it would be a template nobody filled).
set -u
umask 077
here="$(cd "$(dirname "$0")" && pwd)"
die() { echo "JOIN: STOP $*"; exit 2; }
[ "$#" -ge 3 ] || die "usage"
run=$(cd "$1" 2>/dev/null && pwd -P) || die "no run folder"
name="$2"; shift 2
cd "$run" || die "no run folder"
case "$name" in ""|*[!A-Za-z0-9_-]*) die "bad pass name" ;; esac
out="$name.prompt.md"; [ ! -e "$out" ] || die "$out exists; a retry needs a new pass name"
for p in "$@"; do
  f="${p#@}"; [ -f "$f" ] && [ -r "$f" ] || die "cannot read $f"
  case "$p" in @*) continue ;; esac
  grep -q -e '<FILL:' -- "$f"; rc=$?
  [ "$rc" -ne 0 ] || die "$f still holds an unfilled <FILL:"
  [ "$rc" -eq 1 ] || die "cannot check $f"
done
for p in "$@"; do { cat -- "${p#@}" && echo; } >> "$out" || { rm -f "$out"; die "cannot copy ${p#@}"; }; done
bash "$here/scan.sh" "$run/$out"
