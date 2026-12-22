#!/usr/bin/env bash
# Builds the patch a review sends, the same way every time, so the pin check
# can re-create it byte for byte. Never touches the real staging area.
# Usage: make-patch.sh branch      <repo root> <out file> <base ref>
#        make-patch.sh uncommitted <repo root> <out file> [--names-ok <code>]
#        make-patch.sh docs        <docs dir>  <out file> <file> [<file> ...]
#        make-patch.sh cocoder     <worktree>  <out file> <base commit> <git dir>
# <out file> is an absolute path. Exit 0 with FILES, SHA256 and, for a repo,
# HEAD lines; 3 = the user must approve the file names first, nothing was read
# or written; 4 = nothing to review; 2 = error.
set -u
umask 077
die() { echo "PATCH: ERROR $*"; exit 2; }
[ "$#" -ge 3 ] || die "usage"
mode="$1"; root="$2"; out="$3"; shift 3
case "$out" in /*) ;; *) die "<out file> must be an absolute path" ;; esac
here=$(cd "$(dirname "$0")" && pwd -P)
root=$(cd "$root" 2>/dev/null && pwd -P) || die "no such directory"
cd "$root" || die "no such directory"
case "$mode:$here/" in docs:*) ;; *:"$root"/*) die "these scripts are inside the repo under review, so the change could rewrite its own checks; install the plugin outside it" ;; esac
sha() {
  local s; if command -v shasum >/dev/null 2>&1; then s=$(shasum -a 256 < "$1"); else s=$(sha256sum < "$1"); fi || return 1
  s="${s%% *}"; [ "${#s}" -eq 64 ] || return 1; case "$s" in *[!0-9a-f]*) return 1 ;; esac; printf '%s\n' "$s"
}
D="diff --no-ext-diff --no-textconv --no-color"
risky='(^|/)(\.env[^/]*|\.netrc|\.npmrc|\.pypirc|id_(rsa|dsa|ecdsa|ed25519)[^/]*|[^/]*(credential|secret)[^/]*|[^/]*\.(pem|key|p12|pfx|jks|keystore|kdbx|dump|bak|sqlite3?|sql|sql\.gz))$'
# Raw names, one per line. Git's normal output puts quotes round unusual names,
# which would hide them from the pattern; -z does not.
lines() { tr '\n\000' '?\n'; }
risky_names() { LC_ALL=C grep -a -E -i -e "$risky" || true; }
tmp="$out.tmp.$$"; idx="$out.idx.$$"; obj="$out.obj.$$"; list="$out.names.$$"
trap 'rm -rf "$tmp" "$idx" "$idx.lock" "$obj" "$list"' EXIT
case "$mode" in
  branch)
    [ "$#" -eq 1 ] || die "branch mode needs the base ref"
    base=$(git rev-parse --verify --quiet --end-of-options "$1^{commit}") || die "unknown base ref"
    git diff -z --name-only "$base...HEAD" > "$list" || die "git diff failed"
    named=$(lines < "$list" | risky_names)
    [ -z "$named" ] || { echo "SECRET-LIKE NAMES (committed):"; printf '%s\n' "$named"; }
    # shellcheck disable=SC2086
    git $D "$base...HEAD" > "$tmp" || die "git diff failed" ;;
  uncommitted)
    git ls-files -z --others --exclude-standard -- ':/' > "$list" || die "git ls-files failed"
    new=$(lines < "$list"); count=$(printf '%s' "$new" | grep -a -c '' || true)
    { git diff -z --name-only HEAD && git diff -z --cached --name-only HEAD; } >> "$list" || die "git diff failed"
    named=$(lines < "$list" | risky_names | sort -u)
    code=$(sha "$list") || die "cannot hash the file list"; code="${code%"${code#????????????}"}"
    [ -z "$new" ] || { echo "UNTRACKED ($count):"; printf '%s\n' "$new"; }
    if [ -n "$named" ] || [ "$count" -gt 20 ]; then
      if [ "${1:-}" != "--names-ok" ] || [ "${2:-}" != "$code" ]; then
        [ -z "$named" ] || { echo "SECRET-LIKE NAMES:"; printf '%s\n' "$named"; }
        echo "PATCH: NEEDS-OK (after the user's yes: --names-ok $code)"; exit 3
      fi
    fi
    real=$(git rev-parse --git-path index) || die "no index"
    if [ -f "$real" ]; then cp "$real" "$idx" || die "cannot copy the index"; fi
    GIT_INDEX_FILE="$idx" git add --intent-to-add --all -- ':/' || die "git add failed"
    # shellcheck disable=SC2086
    GIT_INDEX_FILE="$idx" git $D HEAD > "$tmp" || die "git diff failed"
    # Staged text that was edited again is in neither file nor patch, yet Codex can read it.
    rm -f "$out.staged"
    if ! git diff --cached --quiet HEAD && ! git diff --quiet; then
      # shellcheck disable=SC2086
      git $D --cached HEAD > "$out.staged" || die "git diff failed"
      staged=$(sha "$out.staged") || die "cannot hash the staged text"
      echo "STAGED: $staged"; echo "STAGED-FILE: $out.staged"
    fi ;;
  docs)
    [ "$#" -gt 0 ] || die "docs mode needs file names"
    : > "$tmp" || die "cannot write $out"
    for f in "$@"; do
      case "/$f/" in //*|*/../*) die "not a path inside the docs folder: $f" ;; esac
      [ -f "$f" ] || die "no such file: $f"
      [ -s "$f" ] || die "empty document: $f"
      real=$(cd "$(dirname -- "$f")" && pwd -P) && [ ! -L "$f" ] || die "a link, not a document: $f"
      case "$real/" in "$root"/*) ;; *) die "outside the docs folder: $f" ;; esac
      # Fixed labels: a plain diff -u stamps /dev/null's changing timestamp.
      diff -u --label /dev/null --label "$f" -- /dev/null "$f" >> "$tmp"; [ $? -le 1 ] || die "diff failed on $f"
    done ;;
  cocoder)
    [ "$#" -eq 2 ] || die "cocoder mode needs the base commit and the git dir recorded before the pass"
    base="$1"; gd="$2"
    # The pass could write to the worktree's .git file, so git is told where
    # its data is. New objects go to a temporary store, not the user's repo.
    common=$(git --git-dir="$gd" rev-parse --git-common-dir) || die "bad git dir"
    common=$(cd "$gd" && cd "$common" && pwd -P) && mkdir "$obj" || die "bad git dir"
    # A .gitattributes from the pass must not start one of the user's filters.
    n=0
    while IFS= read -r key; do
      case "$key" in *.required) val=false ;; *) val="" ;; esac
      export "GIT_CONFIG_KEY_$n=$key" "GIT_CONFIG_VALUE_$n=$val"; n=$((n + 1))
    done < <(git --git-dir="$gd" config --name-only --get-regexp '^filter\..*\.(clean|smudge|process|required)$' | sort -u)
    export GIT_CONFIG_COUNT="$n"
    export GIT_OBJECT_DIRECTORY="$obj" GIT_ALTERNATE_OBJECT_DIRECTORIES="$common/objects" GIT_INDEX_FILE="$idx"
    g() { git --git-dir="$gd" --work-tree="$root" -c core.fsmonitor=false -c core.hooksPath=/dev/null "$@"; }
    g read-tree "$base" && g add -A || die "git add failed"
    # shellcheck disable=SC2086
    g $D --cached --binary "$base" > "$tmp" || die "git diff failed" ;;
  *) die "unknown mode $mode" ;;
esac
if [ "$mode" = docs ]; then files=$#; [ -s "$tmp" ] || files=0; else files=$(grep -a -c '^diff --git ' "$tmp" || true); fi
[ "$files" -gt 0 ] || { rm -f "$out.staged"; echo "PATCH: EMPTY (nothing to review)"; exit 4; }
digest=$(sha "$tmp") || die "cannot hash the patch"
mv -f "$tmp" "$out" || die "cannot write $out"
echo "FILES: $files"
binary=$(grep -a -c '^Binary files ' "$out" || true); [ "$binary" -eq 0 ] || echo "BINARY: $binary (their contents are not in the patch and cannot be scanned)"
# What a leg must quote back to prove it opened the patch.
printf 'INSPECTED: %s | %s\n' "$files" "$(grep -a -m1 -E '^(diff --git |\+\+\+ )' "$out")" > "$out.receipt" || die "cannot write the receipt"
echo "SHA256: $digest"
case "$mode" in
  branch) echo "HEAD: $(git rev-parse HEAD)"; echo "BASE: $base" ;;
  uncommitted) echo "HEAD: $(git rev-parse HEAD)" ;;
esac
echo "PATCH: OK"
