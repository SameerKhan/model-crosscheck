#!/usr/bin/env bash
# Freezes a plan, brief, pack or ledger before it is sent, and checks later
# that nothing moved. The frozen copy is what every leg reads.
# Usage: freeze.sh <source.md> <frozen.md> [<repo root> <base commit>]
#        freeze.sh --check <frozen.md>     [<repo root> <base commit>]
# The source's first line must be "# <title>"; the copy adds a one-time code to
# it, so a leg that quotes the line proves it read this copy.
# With a repo: HEAD must equal the base and the tree must be clean.
set -u
umask 077
die() { echo "FREEZE: STOP $*"; exit 1; }
sha() { if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1"; else sha256sum "$1"; fi | cut -d' ' -f1; }
check=0; if [ "${1:-}" = "--check" ]; then check=1; shift; fi
if [ "$check" -eq 1 ]; then src=""; dst="${1:-}"; shift || true; else src="${1:-}"; dst="${2:-}"; shift 2 || die "usage"; fi
[ -n "$dst" ] || die "usage"
if [ "$#" -ge 2 ]; then
  head=$(git -C "$1" rev-parse HEAD 2>/dev/null) || die "not a git repo: $1"
  [ "$head" = "$2" ] || die "the repo moved: HEAD is $head, the base is $2"
  st=$(git -c core.fsmonitor=false -C "$1" status --porcelain) || die "git status failed"
  [ -z "$st" ] || die "the working tree is not clean"
fi
if [ "$check" -eq 1 ]; then
  [ -f "$dst" ] && [ -f "$dst.sha256" ] || die "no frozen copy at $dst"
  [ "$(sha "$dst")" = "$(cat "$dst.sha256")" ] || die "the frozen copy changed"
  echo "FREEZE: UNCHANGED"; exit 0
fi
[ -s "$src" ] || die "missing or empty source"
[ ! -e "$dst" ] || die "$dst exists; use a new attempt number"
first=$(head -1 "$src"); case "$first" in "# "?*) ;; *) die "the first line must be '# <title>'" ;; esac
code=$(od -An -N4 -tx1 /dev/urandom | tr -d ' \n'); [ "${#code}" -eq 8 ] || die "no random code"
{ printf '%s [code %s]\n' "$first" "$code"; tail -n +2 "$src"; } > "$dst" || die "cannot write $dst"
chmod 444 "$dst"; sha "$dst" > "$dst.sha256"; head -1 "$dst" > "$dst.receipt"
echo "FIRST LINE: $(head -1 "$dst")"; echo "SHA256: $(cat "$dst.sha256")"; echo "FREEZE: OK"
