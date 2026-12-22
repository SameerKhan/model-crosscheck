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
sha() {
  local s; if command -v shasum >/dev/null 2>&1; then s=$(shasum -a 256 < "$1"); else s=$(sha256sum < "$1"); fi || return 1
  s="${s%% *}"; [ "${#s}" -eq 64 ] || return 1; case "$s" in *[!0-9a-f]*) return 1 ;; esac; printf '%s\n' "$s"
}
check=0; if [ "${1:-}" = "--check" ]; then check=1; shift; fi
if [ "$check" -eq 1 ]; then src=""; dst="${1:-}"; shift || true; else src="${1:-}"; dst="${2:-}"; shift 2 || die "usage"; fi
[ -n "$dst" ] || die "usage"
case "$#" in 0|2) ;; *) die "give both the repo root and the base commit, or neither" ;; esac
if [ "$#" -eq 2 ]; then
  head=$(git -C "$1" rev-parse HEAD 2>/dev/null) || die "not a git repo: $1"
  [ "$head" = "$2" ] || die "the repo moved: HEAD is $head, the base is $2"
  st=$(git -c core.fsmonitor=false -C "$1" status --porcelain) || die "git status failed"
  [ -z "$st" ] || die "the working tree is not clean"
fi
if [ "$check" -eq 1 ]; then
  [ -f "$dst" ] && [ -s "$dst.sha256" ] || die "no frozen copy at $dst"
  now=$(sha "$dst") || die "cannot hash $dst"
  [ "$now" = "$(cat "$dst.sha256")" ] || die "the frozen copy changed"
  echo "FREEZE: UNCHANGED"; exit 0
fi
[ -s "$src" ] || die "missing or empty source"
[ ! -e "$dst" ] || die "$dst exists; use a new name"
first=$(head -1 "$src"); case "$first" in "# "?*) ;; *) die "the first line must be '# <title>'" ;; esac
code=$(od -An -N4 -tx1 /dev/urandom | tr -d ' \n'); [ "${#code}" -eq 8 ] || die "no random code"
{ printf '%s [code %s]\n' "$first" "$code" && tail -n +2 "$src"; } > "$dst" || { rm -f "$dst"; die "cannot write $dst"; }
digest=$(sha "$dst") || { rm -f "$dst"; die "cannot hash $dst"; }
chmod 400 "$dst" && printf '%s\n' "$digest" > "$dst.sha256" || die "cannot write $dst.sha256"
# The title is not printed: the file has not been scanned yet.
echo "SHA256: $digest"; echo "FREEZE: OK"
