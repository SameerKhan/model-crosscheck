#!/usr/bin/env bash
# Builds the patch a review sends, the same way every time, so the pin check
# can re-create it byte for byte. Never touches the real staging area.
# Usage: make-patch.sh branch      <repo root> <out file> <base ref>
#        make-patch.sh uncommitted <repo root> <out file> [--names-ok]
#        make-patch.sh docs        <docs dir>  <out file> <file> [<file> ...]
# Exit 0 with FILES, SHA256, HEAD (and BASE, DIRTY) lines; 3 = file names need
# the user's yes first, nothing was read or written; 4 = nothing to review;
# 2 = error.
set -u
umask 077
die() { echo "PATCH: ERROR $*"; exit 2; }
[ "$#" -ge 3 ] || die "usage"
mode="$1"; root="$2"; out="$3"; shift 3
cd "$root" 2>/dev/null || die "no such directory: $root"
sha() { if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1"; else sha256sum "$1"; fi | cut -d' ' -f1; }
D="diff --no-ext-diff --no-textconv --no-color"
risky='(^|/)(\.env[^/]*|\.netrc|\.npmrc|\.pypirc|id_(rsa|dsa|ecdsa|ed25519)[^/]*|[^/]*(credential|secret)[^/]*|[^/]*\.(pem|key|p12|pfx|jks|keystore|kdbx|dump|bak|sqlite3?|sql|sql\.gz))$'
tmp="$out.tmp.$$"; idx="$out.idx.$$"
trap 'rm -f "$tmp" "$idx" "$idx.lock"' EXIT
case "$mode" in
  branch)
    [ "$#" -eq 1 ] || die "branch mode needs the base ref"
    base=$(git rev-parse --verify --quiet --end-of-options "$1^{commit}") || die "unknown base ref"
    # shellcheck disable=SC2086
    git $D "$base...HEAD" > "$tmp" || die "git diff failed"
    pat='^diff --git' ;;
  uncommitted)
    new=$(git ls-files --others --exclude-standard -- ':/') || die "git ls-files failed"
    count=$(printf '%s' "$new" | grep -c '' || true)
    named=$( { printf '%s\n' "$new"; git diff --name-only HEAD; } | LC_ALL=C grep -E -i -e "$risky" || true)
    [ -z "$new" ] || { echo "UNTRACKED ($count):"; printf '%s\n' "$new" | head -40; }
    if [ "${1:-}" != "--names-ok" ] && { [ -n "$named" ] || [ "$count" -gt 20 ]; }; then
      [ -z "$named" ] || { echo "SECRET-LIKE NAMES:"; printf '%s\n' "$named"; }
      echo "PATCH: NEEDS-OK"; exit 3
    fi
    real=$(git rev-parse --git-path index) || die "no index"
    if [ -f "$real" ]; then cp "$real" "$idx" || die "cannot copy the index"; fi
    GIT_INDEX_FILE="$idx" git add --intent-to-add --all -- ':/' || die "git add failed"
    # shellcheck disable=SC2086
    GIT_INDEX_FILE="$idx" git $D HEAD > "$tmp" || die "git diff failed"
    pat='^diff --git' ;;
  docs)
    [ "$#" -gt 0 ] || die "docs mode needs file names"
    : > "$tmp"
    for f in "$@"; do
      [ -f "$f" ] || die "no such file: $f"
      # Fixed labels: a plain diff -u stamps /dev/null's changing timestamp.
      diff -u --label /dev/null --label "$f" /dev/null "$f" >> "$tmp"; [ $? -le 1 ] || die "diff failed on $f"
    done
    pat='^+++ ' ;;
  *) die "unknown mode $mode" ;;
esac
files=$(grep -c "$pat" "$tmp" || true)
[ "$files" -gt 0 ] || { echo "PATCH: EMPTY (nothing to review)"; exit 4; }
mv -f "$tmp" "$out" || die "cannot write $out"
echo "FILES: $files"
# What a leg must quote back to prove it opened the patch.
printf 'INSPECTED: %s | %s\n' "$files" "$(grep -m1 -E '^(diff --git |\+\+\+ )' "$out")" > "$out.receipt"
echo "SHA256: $(sha "$out")"
if [ "$mode" != docs ]; then
  echo "HEAD: $(git rev-parse HEAD)"
  [ "$mode" != branch ] || { echo "BASE: $base"; if [ -n "$(git -c core.fsmonitor=false status --porcelain | head -1)" ]; then echo "DIRTY: yes"; else echo "DIRTY: no"; fi; }
fi
echo "PATCH: OK"
