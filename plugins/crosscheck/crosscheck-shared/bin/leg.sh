#!/usr/bin/env bash
# Launches ONE external pass with every safety flag set, scans what it sends,
# stops it at its time limit and checks the reply. Run it in the background.
#
# leg.sh codex  --run <run folder> --name <pass> --dir <dir> --model gpt-... --effort high
#               [--web | --write | --review-base <ref> | --review-uncommitted]
# leg.sh gemini --run <run folder> --name <pass> --dir <dir> --model gemini-... [--read <file or dir>]...
# Both: [--limit <minutes>] [--receipt-file <file> [--receipt-prefix <text>]] [--verdict "A|B"] [--scan-ok]
#
# --receipt-file: the reply must open with the prefix plus that file's first line.
# Prompt in:  <run folder>/<pass>.prompt.md (none for a built-in review)
# Reply out:  <run folder>/out/<pass>.out, diagnostics in <pass>.log
# Prints one status line, never the reply, so nothing surfaces early:
#   LEG <pass>: OK ...      exit 0
#   LEG <pass>: FAILED ...  exit 1  (launched, but the reply does not count)
#   LEG <pass>: REFUSED ... exit 2  (nothing was sent)
set -u
umask 077
# One function, so bash reads the whole file before running it: a plugin
# update during a 30-minute pass must not change the script under it.
main() {
here="$(cd "$(dirname "$0")" && pwd)"
vendor="${1:-}"; [ "$#" -gt 0 ] && shift
run=""; name="?"; dir=""; model=""; effort=""; limit=""; receipt=""; prefix=""; verdict=""; web=0; write=0; base=""; uncommitted=0; scan_ok=0; reads=()
refuse() { echo "LEG $name: REFUSED $*"; exit 2; }
while [ "$#" -gt 0 ]; do
  case "$1" in
    --web) web=1; shift; continue ;;
    --write) write=1; shift; continue ;;
    --review-uncommitted) uncommitted=1; shift; continue ;;
    --scan-ok) scan_ok=1; shift; continue ;;
  esac
  [ "$#" -ge 2 ] || refuse "$1 needs a value"
  case "$1" in
    --run) run="$2" ;; --name) name="$2" ;; --dir) dir="$2" ;; --model) model="$2" ;; --effort) effort="$2" ;;
    --limit) limit="$2" ;; --receipt-file) receipt="$2" ;; --receipt-prefix) prefix="$2" ;; --verdict) verdict="$2" ;; --review-base) base="$2" ;;
    --read) reads+=("$2") ;;
    *) refuse "unknown option $1" ;;
  esac
  shift 2
done
case "$name" in ""|*[!A-Za-z0-9_-]*) name="?"; refuse "bad pass name" ;; esac
[ -d "$run" ] || refuse "no run folder"
[ -d "$dir" ] || refuse "no such directory for --dir"
run=$(cd "$run" && pwd -P); dir=$(cd "$dir" && pwd -P)
mkdir -p "$run/out" "$run/private" || refuse "cannot write in the run folder"
out="$run/out/$name.out"; log="$run/out/$name.log"; prompt="$run/$name.prompt.md"
if [ -e "$out" ] || [ -e "$log" ]; then refuse "pass name already used; a retry needs a new name, such as $name-r2"; fi
[ -z "$receipt" ] || [ -s "$receipt" ] || refuse "missing receipt file $receipt"
case "$limit" in *[!0-9]*) refuse "--limit is a number of minutes" ;; esac
review=0; if [ -n "$base" ] || [ "$uncommitted" -eq 1 ]; then review=1; fi
[ $((web + write + review)) -le 1 ] || refuse "--web, --write and a review cannot be combined"
[ -z "$base" ] || [ "$uncommitted" -eq 0 ] || refuse "choose one review scope"

if [ "$review" -eq 0 ]; then
  [ -s "$prompt" ] || refuse "missing or empty prompt file $prompt"
  scan=$(bash "$here/scan.sh" "$prompt"); rc=$?
  if [ "$rc" -ne 0 ] && ! { [ "$rc" -eq 1 ] && [ "$scan_ok" -eq 1 ]; }; then printf '%s\n' "$scan"; refuse "secret scan"; fi
fi

case "$vendor" in
  codex)
    case "$model" in gpt-*[!A-Za-z0-9.-]*) refuse "bad model name" ;; gpt-*) ;; *) refuse "the Codex seat needs a gpt- model" ;; esac
    case "$effort" in high|xhigh|max) ;; *) refuse "effort must be high, xhigh or max" ;; esac
    [ "${#reads[@]}" -eq 0 ] || refuse "--read is for gemini only"
    # Apps, plugins and hooks load even with --ignore-user-config, and web
    # search is on by default: a reviewer of untrusted input gets none of them.
    cmd=(codex exec --ephemeral --ignore-user-config --disable apps --disable plugins --disable hooks -m "$model" -c "model_reasoning_effort=\"$effort\"")
    if [ "$web" -eq 1 ]; then
      # The web auditor reads its material on stdin, so it gets no shell: an
      # injected page then has no way to open a local text file.
      cmd+=(-c tools.web_search=true --disable shell_tool --disable unified_exec)
    else cmd+=(-c web_search=disabled)
    fi
    if [ "$write" -eq 1 ]; then
      case "$dir" in "$run"/*) ;; *) refuse "--write works only in a worktree inside the run folder" ;; esac
      cmd+=(--sandbox workspace-write)
    else
      cmd+=(-s read-only)
    fi
    git -C "$dir" rev-parse --is-inside-work-tree >/dev/null 2>&1 || cmd+=(--skip-git-repo-check)
    if [ "$review" -eq 1 ]; then
      if [ "$uncommitted" -eq 1 ]; then cmd+=(review --uncommitted -o "$out")
      else
        git -C "$dir" rev-parse --verify --quiet --end-of-options "$base^{commit}" >/dev/null || refuse "unknown review base"
        cmd+=(review --base "$base" -o "$out")
      fi
      input=/dev/null
    else
      cmd+=(--no-subagents -o "$out" -); input="$prompt"
    fi
    sink="$log"
    if [ -z "$limit" ]; then case "$effort" in xhigh|max) limit=45 ;; *) limit=30 ;; esac; fi ;;
  gemini)
    case "$model" in gemini-*[!A-Za-z0-9.-]*) refuse "bad model name" ;; gemini-*) ;; *) refuse "the Gemini seat needs a gemini- model" ;; esac
    [ $((web + write + review)) -eq 0 ] || refuse "that mode is for codex only"
    agy=$(command -v agy || true); [ -n "$agy" ] || agy="$HOME/.local/bin/agy"
    [ -x "$agy" ] || refuse "agy is not installed"
    [ -n "$limit" ] || limit=12
    # Session-only rules, enforced by the CLI: deny beats any allow rule the
    # user's own settings hold. "~" is not expanded there, so paths are absolute.
    rules="$run/out/$name.rules.json"
    ok_path() { case "$1" in *[\"\\\(\)]*) refuse "a path holds a character the rules file cannot carry: $1" ;; esac; }
    allow="\"read_file($dir)\""; ok_path "$dir"
    for r in ${reads[@]+"${reads[@]}"}; do
      [ -e "$r" ] || refuse "no such --read path: $r"
      r="$(cd "$(dirname "$r")" && pwd -P)/$(basename "$r")"; ok_path "$r"; allow="$allow,\"read_file($r)\""
    done
    ok_path "$run"; ok_path "$HOME"
    deny="\"command(*)\",\"write_file(*)\",\"mcp(*)\",\"execute_url(*)\",\"download_url(*)\",\"read_file($run/out)\",\"read_file($run/private)\""
    for s in .claude.json .claude/.credentials.json .codex .gemini .aws .ssh .gnupg .netrc .npmrc .docker .kube .config/gh .config/gcloud Library/Keychains; do deny="$deny,\"read_file($HOME/$s)\""; done
    while IFS= read -r e; do
      [ -n "$e" ] || continue
      ok_path "$e"; deny="$deny,\"read_file($e)\""
    done <<ENVS
$(find "$dir" -maxdepth 5 \( -name node_modules -o -name .git \) -prune -o -name '.env*' -print 2>/dev/null | head -200)
ENVS
    printf '{"permissions":{"allow":[%s],"deny":[%s]}}\n' "$allow" "$deny" > "$rules" || refuse "cannot write the rules file"
    cmd=("$agy" --sandbox --model "$model" --settings "$rules" --print-timeout "${limit}m" -p "$(cat "$prompt")")
    input=/dev/null; sink="$out" ;;
  *) refuse "first argument must be codex or gemini" ;;
esac
command -v "${cmd[0]}" >/dev/null 2>&1 || refuse "${cmd[0]} is not installed"

SECONDS=0; child=""
stop_child() { [ -z "$child" ] || { kill -TERM -- "-$child" 2>/dev/null; sleep 2; kill -KILL -- "-$child" 2>/dev/null; }; }
trap 'stop_child; echo "LEG $name: FAILED stopped after ${SECONDS}s"; exit 1' TERM INT HUP
set -m
( cd "$dir" && exec "${cmd[@]}" ) < "$input" > "$sink" 2> "$log" &
child=$!
set +m
timed_out=0
while kill -0 "$child" 2>/dev/null; do
  if [ "$SECONDS" -ge $((limit * 60 + 30)) ]; then timed_out=1; stop_child; break; fi
  sleep "${CROSSCHECK_POLL:-2}"
done
wait "$child" 2>/dev/null; code=$?
trap - TERM INT HUP
fail() { echo "LEG $name: FAILED $* (${SECONDS}s, exit $code, log $log)"; exit 1; }
[ "$timed_out" -eq 0 ] || fail "timed out at $limit minutes"
[ -s "$out" ] || fail "no reply$(grep -m1 -oiE 'at capacity|quota reached|RESOURCE_EXHAUSTED|sign in|not logged in|code-mode host|unexpected argument|invalid_request_error|trusted directory|timed? ?out' "$log" 2>/dev/null | sed 's/^/: /')"
[ "$code" -eq 0 ] || fail "the CLI reported an error"
plain() { tr -d '`*\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'; }
if [ -n "$receipt" ]; then
  first=$(plain < "$out" | grep -m1 .); want=$(printf '%s%s\n' "$prefix" "$(head -1 "$receipt")" | plain)
  [ "$first" = "$want" ] || fail "wrong or missing receipt line"
fi
if [ -n "$verdict" ]; then
  lines=$(plain < "$out" | grep -E '^Verdict: ' || true)
  [ "$(printf '%s\n' "$lines" | grep -c .)" -eq 1 ] || fail "needs exactly one Verdict line"
  printf '%s\n' "$lines" | grep -qxE "Verdict: ($verdict)\.?" || fail "verdict is not one the prompt allows"
  [ "$(plain < "$out" | grep . | tail -1)" = "$lines" ] || fail "the reply does not end at its verdict (cut off or continued)"
fi
echo "LEG $name: OK ($model${effort:+ $effort}, ${SECONDS}s, $(wc -c < "$out" | tr -d ' ') bytes)"
}
main "$@"; exit
