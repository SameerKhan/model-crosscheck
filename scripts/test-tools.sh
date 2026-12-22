#!/usr/bin/env bash
# Behaviour tests for plugins/crosscheck/crosscheck-shared/bin. No network, no
# model calls. Each case is a bug that shipped once. CI runs it on every push.
set -u
BIN="$(cd "$(dirname "$0")/../plugins/crosscheck/crosscheck-shared/bin" && pwd)"
T=$(mktemp -d "${TMPDIR:-/tmp}/crosscheck-test.XXXXXX"); T=$(cd "$T" && pwd -P); trap 'rm -rf "$T"' EXIT
pass=0; failed=0
is() { if [ "$2" = "$3" ]; then pass=$((pass + 1)); else failed=$((failed + 1)); echo "FAIL: $1: expected [$2], got [$3]"; fi; }
has() { case "$3" in *"$2"*) pass=$((pass + 1)) ;; *) failed=$((failed + 1)); echo "FAIL: $1: [$2] not in [$3]" ;; esac; }
hasnt() { case "$3" in *"$2"*) failed=$((failed + 1)); echo "FAIL: $1: [$2] found in [$3]" ;; *) pass=$((pass + 1)) ;; esac; }
g() { git -C "$T/r" -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false "$@"; }

# scan.sh: clean, hit without the value, and every way it could fail open.
printf 'plain text\n' > "$T/clean.txt"
fake="AKIA""ABCDEFGHIJKLMNOP"; printf 'one\nkey %s\n' "$fake" > "$T/hit.txt"
o=$(bash "$BIN/scan.sh" "$T/clean.txt"); is "scan clean exit" 0 $?; has "scan clean" "SCAN: CLEAN" "$o"
o=$(bash "$BIN/scan.sh" "$T/clean.txt" "$T/hit.txt"); is "scan hit exit" 1 $?; has "scan hit line" "hit.txt:2:pattern-" "$o"; has "scan hit" "SCAN: HIT" "$o"; hasnt "scan never prints the value" "$fake" "$o"
printf 'x\0y %s\n' "$fake" > "$T/bin.dat"; o=$(bash "$BIN/scan.sh" "$T/bin.dat"); is "scan binary input" 1 $?
o=$(CROSSCHECK_PATTERNS="$T/none" bash "$BIN/scan.sh" "$T/clean.txt"); is "scan missing patterns" 2 $?; hasnt "missing patterns not clean" "CLEAN" "$o"
: > "$T/empty"; o=$(CROSSCHECK_PATTERNS="$T/empty" bash "$BIN/scan.sh" "$T/clean.txt"); is "scan empty patterns" 2 $?
printf '\n\n' > "$T/blank"; o=$(CROSSCHECK_PATTERNS="$T/blank" bash "$BIN/scan.sh" "$T/clean.txt"); is "scan blank patterns" 2 $?
printf '(\n' > "$T/badre"; o=$(CROSSCHECK_PATTERNS="$T/badre" bash "$BIN/scan.sh" "$T/clean.txt"); is "scan bad regex" 2 $?
o=$(bash "$BIN/scan.sh" "$T/absent.txt"); is "scan missing input" 2 $?
o=$(bash "$BIN/scan.sh"); is "scan no input" 2 $?

# legs.sh: a leg whose prompt mentions grep must still be seen.
mkdir -p "$T/run.abc"
bash -c 'sleep 30; : "$1"' leg "use grep_search and awk; read $T/run.abc/out/gemini.out" & leg=$!
sleep 1
o=$(bash "$BIN/legs.sh" "$T/run.abc"); is "legs alive exit" 1 $?; has "legs finds the pid" "$leg " "$o"
o=$(bash "$BIN/legs.sh" "$T/run.abc" gemini); has "legs by name" "$leg " "$o"
o=$(bash "$BIN/legs.sh" "$T/run.abc" walk); is "legs other name" "LEGS: NONE" "$o"
kill "$leg" 2>/dev/null; wait "$leg" 2>/dev/null
o=$(bash "$BIN/legs.sh" "$T/run.abc"); is "legs gone" "LEGS: NONE" "$o"

# make-patch.sh: scope, untouched index, name screen, stable bytes.
mkdir "$T/r" "$T/out"; git init -q "$T/r"; g checkout -q -b main
printf 'a\n' > "$T/r/a.txt"; g add a.txt; g commit -qm one; first=$(g rev-parse HEAD)
o=$(bash "$BIN/make-patch.sh" uncommitted "$T/r" "$T/out/p"); is "patch empty exit" 4 $?
printf 'b\n' > "$T/r/new.txt"; printf 'staged\n' > "$T/r/s.txt"; g add s.txt; before=$(g status --porcelain)
o=$(bash "$BIN/make-patch.sh" uncommitted "$T/r" "$T/out/p"); is "patch uncommitted exit" 0 $?; has "patch counts new and staged" "FILES: 2" "$o"
is "staging area untouched" "$before" "$(g status --porcelain)"
one=$(printf '%s\n' "$o" | grep SHA256); two=$(bash "$BIN/make-patch.sh" uncommitted "$T/r" "$T/out/q" | grep SHA256); is "patch is reproducible" "$one" "$two"
is "no temp files left" "p p.receipt q q.receipt" "$(ls "$T/out" | tr '\n' ' ' | sed 's/ $//')"
printf 'X=1\n' > "$T/r/.env.local"; rm -f "$T/out/z"
o=$(bash "$BIN/make-patch.sh" uncommitted "$T/r" "$T/out/z"); is "secret name stops" 3 $?; has "names it" ".env.local" "$o"; is "nothing written" "no" "$([ -e "$T/out/z" ] && echo yes || echo no)"
o=$(bash "$BIN/make-patch.sh" uncommitted "$T/r" "$T/out/z" --names-ok); is "names ok" 0 $?; rm "$T/r/.env.local"
g add new.txt; g commit -qm two
o=$(bash "$BIN/make-patch.sh" branch "$T/r" "$T/out/b" "$first"); is "branch exit" 0 $?; has "branch clean" "DIRTY: no" "$o"
printf 'edit\n' >> "$T/r/a.txt"; o=$(bash "$BIN/make-patch.sh" branch "$T/r" "$T/out/b" "$first"); has "branch dirty flagged" "DIRTY: yes" "$o"; hasnt "dirty edit stays out" "edit" "$(cat "$T/out/b")"
o=$(bash "$BIN/make-patch.sh" branch "$T/r" "$T/out/b" '$(touch pwned)'); is "hostile ref refused" 2 $?; is "hostile ref not run" "no" "$([ -e "$T/r/pwned" ] && echo yes || echo no)"
mkdir "$T/docs"; printf 'doc\n' > "$T/docs/d.md"
one=$(bash "$BIN/make-patch.sh" docs "$T/docs" "$T/out/d1" d.md | grep SHA256); sleep 1; two=$(bash "$BIN/make-patch.sh" docs "$T/docs" "$T/out/d2" d.md | grep SHA256); is "docs patch is reproducible" "$one" "$two"; has "docs patch has a hash" "SHA256: " "$one"

# preflight.sh, with stand-in CLIs.
mkdir "$T/fake"
cat > "$T/fake/codex" <<'X'
#!/usr/bin/env bash
case "$1" in login) exit "${LOGIN:-0}" ;; debug) echo '{"models":[{"slug":"gpt-new","visibility":"list","supported_reasoning_levels":[{"effort":"high"}]},{"slug":"gpt-old","visibility":"hide","upgrade":{"model":"gpt-new","retirement_at":"2020-01-01T00:00:00Z"}},{"slug":"gpt-soon","upgrade":{"model":"gpt-new","retirement_at":"2999-01-01T00:00:00Z"}}]}' ;; esac
X
cat > "$T/fake/agy" <<'X'
#!/usr/bin/env bash
case "$1" in models) echo "gemini-4-neon-high"; echo "claude-opus-5-5" ;; usage) echo "{\"command\":{\"data\":{\"groups\":[{\"name\":\"Gemini Models\",\"buckets\":[{\"window\":\"5h\",\"remaining_fraction\":${LEFT:-0.5},\"reset_time\":\"2030-01-01T00:00:00Z\"}]}]}}}" ;; esac
X
chmod +x "$T/fake/"*; pf() { PATH="$T/fake:$PATH" bash "$BIN/preflight.sh" "$@"; }
o=$(pf codex=gpt-new:high gemini=gemini-4-neon-high); is "preflight ok" 0 $?; has "codex ok" "CODEX: OK" "$o"; has "gemini ok" "GEMINI: OK" "$o"
o=$(pf codex=gpt-old:high); is "retired model stops" 1 $?; has "names the replacement" "use gpt-new" "$o"
o=$(pf codex=gpt-soon:high); is "retiring model warns" 0 $?; has "warns" "WARN" "$o"
o=$(pf codex=gpt-new:xhigh); is "unknown effort stops" 1 $?
o=$(pf codex=gpt-none:high); is "unknown model stops" 1 $?
o=$(LOGIN=1 pf codex=gpt-new:high); is "logged out stops" 1 $?
o=$(LEFT=0 pf gemini=gemini-4-neon-high); is "no quota stops" 1 $?; has "says when it resets" "2030-01-01" "$o"
o=$(pf gemini=claude-opus-5-5); is "non-Gemini seat refused" 1 $?
o=$(pf gemini=gemini-4-neon); is "partial name refused" 1 $?

# freeze.sh and join.sh.
F="$T/fr"; mkdir "$F"; printf '# My plan (v1)\nbody\n' > "$F/plan.md"
o=$(bash "$BIN/freeze.sh" "$F/plan.md" "$F/p-a1.md"); is "freeze ok" 0 $?; has "code added" "[code " "$(head -1 "$F/p-a1.md")"
o=$(bash "$BIN/freeze.sh" --check "$F/p-a1.md"); is "freeze unchanged" 0 $?
o=$(bash "$BIN/freeze.sh" "$F/plan.md" "$F/p-a1.md"); is "freeze never overwrites" 1 $?
chmod 644 "$F/p-a1.md"; echo x >> "$F/p-a1.md"; o=$(bash "$BIN/freeze.sh" --check "$F/p-a1.md"); is "freeze sees a change" 1 $?
o=$(bash "$BIN/freeze.sh" "$F/plan.md" "$F/p-a2.md" "$T/r" "$(g rev-parse HEAD)"); is "freeze refuses a dirty tree" 1 $?; has "says why" "not clean" "$o"
g checkout -q -- a.txt; o=$(bash "$BIN/freeze.sh" "$F/plan.md" "$F/p-a2.md" "$T/r" "$first"); is "freeze refuses a moved base" 1 $?
o=$(bash "$BIN/freeze.sh" "$F/plan.md" "$F/p-a2.md" "$T/r" "$(g rev-parse HEAD)"); is "freeze clean repo" 0 $?
printf 'do <FILL: this>\n' > "$F/tpl.md"; printf 'do it\n' > "$F/ok.md"; printf 'code with <FILL: in it\n' > "$F/mat.md"
o=$(bash "$BIN/join.sh" "$F" one tpl.md); is "unfilled template stops" 2 $?
o=$(bash "$BIN/join.sh" "$F" one ok.md @mat.md); is "material may hold the marker" 0 $?; has "joined and scanned" "SCAN: CLEAN" "$o"
o=$(bash "$BIN/join.sh" "$F" one ok.md); is "prompt never overwritten" 2 $?

# leg.sh, with stand-in CLIs that record their arguments.
L=$(mktemp -d "$T/leg.XXXXXX"); mkdir "$L/docs"; printf 'READ code\n' > "$L/r"; export ARGS="$T/args" MODE=ok
cat > "$T/fake/codex" <<'X'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$ARGS"; while [ $# -gt 0 ]; do [ "$1" = -o ] && o="$2"; shift; done; cat > /dev/null
case "$MODE" in capacity) echo "Selected model is at capacity"; exit 0 ;; slow) sleep 60 & wait ;; cut) printf 'PLAN: READ code\nfindings and then' > "$o" ;; two) printf 'PLAN: READ code\nVerdict: SOUND\nVerdict: SOUND\n' > "$o" ;; wrong) printf 'PLAN: other\nVerdict: SOUND\n' > "$o" ;; crash) printf 'PLAN: READ code\nVerdict: SOUND\n' > "$o"; exit 3 ;; *) printf '`PLAN: READ code`\ntext\n**Verdict: SOUND**\n' > "$o" ;; esac
X
cat > "$T/fake/agy" <<'X'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$ARGS"; [ "$MODE" = quota ] && { echo "Individual quota reached" >&2; exit 1; }; printf 'READ: READ code\nVerdict: SOUND\n'
X
leg() { local v="$1" n="$2"; shift 2; printf 'do it\n' > "$L/$n.prompt.md"; PATH="$T/fake:$PATH" CROSSCHECK_POLL=0.1 bash "$BIN/leg.sh" "$v" --run "$L" --name "$n" --dir "$L/docs" "$@"; }
cx() { leg codex "$@" --model gpt-x --effort high --receipt-file "$L/r" --receipt-prefix "PLAN: " --verdict "SOUND|NEEDS-CHANGES"; }
o=$(cx c1); is "codex ok" 0 $?; has "codex ok line" "LEG c1: OK" "$o"; a=" $(tr '\n' ' ' < "$ARGS")"
for flag in "--ephemeral" "--ignore-user-config" "--disable apps" "--disable plugins" "--disable hooks" "--no-subagents" "web_search=disabled" "-s read-only" "-m gpt-x" 'model_reasoning_effort="high"' "--skip-git-repo-check"; do has "codex passes $flag" " $flag " "$a"; done
o=$(cx c1); is "used pass name refused" 2 $?
for m in capacity cut two wrong crash; do o=$(MODE=$m cx "c-$m"); is "codex $m fails" 1 $?; done
has "capacity named" "at capacity" "$(MODE=capacity cx c-cap2)"
o=$(cx c-web --web); has "web auditor has web" "tools.web_search=true" "$(cat "$ARGS")"; hasnt "web auditor not disabled" "web_search=disabled" "$(cat "$ARGS")"; has "web auditor has no shell" "shell_tool" "$(cat "$ARGS")"
o=$(cx c-write --write); is "write outside a run worktree refused" 0 $?; has "write sandbox" "workspace-write" "$(cat "$ARGS")"
o=$(printf 'x\n' > "$L/w2.prompt.md"; PATH="$T/fake:$PATH" bash "$BIN/leg.sh" codex --run "$L" --name w2 --dir "$T/r" --model gpt-x --effort high --write); is "write in a real repo refused" 2 $?
o=$(PATH="$T/fake:$PATH" bash "$BIN/leg.sh" codex --run "$L" --name rv --dir "$T/r" --model gpt-x --effort high --review-base "$first"); is "built-in review ok" 0 $?; a=" $(tr '\n' ' ' < "$ARGS")"; has "review form" " review --base $first " "$a"; hasnt "review rejects --no-subagents" "--no-subagents" "$a"
o=$(PATH="$T/fake:$PATH" bash "$BIN/leg.sh" codex --run "$L" --name rv2 --dir "$T/r" --model gpt-x --effort high --review-base '$(id)'); is "hostile base refused" 2 $?
printf 'key %s\n' "$fake" > "$L/s1.prompt.md"; o=$(PATH="$T/fake:$PATH" bash "$BIN/leg.sh" codex --run "$L" --name s1 --dir "$L/docs" --model gpt-x --effort high); is "secret in prompt refused" 2 $?; hasnt "secret not printed" "$fake" "$o"
o=$(leg codex e1 --model gpt-x --effort ultra); is "ultra refused" 2 $?
o=$(leg codex e2 --model claude-x --effort high); is "wrong lab refused" 2 $?
s0=$SECONDS; o=$(MODE=slow leg codex slow --model gpt-x --effort high --limit 0 & wait); took=$((SECONDS - s0)); is "time limit stops the pass" "yes" "$([ "$took" -lt 50 ] && echo yes || echo "no, ${took}s")"; has "timed out" "timed out" "$o"; is "no process left behind" "LEGS: NONE" "$(bash "$BIN/legs.sh" "$L")"
printf 'READ code\n' > "$L/mat"; mkdir -p "$L/docs/app"; touch "$L/docs/.env.local" "$L/docs/app/.env"
o=$(leg gemini g1 --model gemini-x --read "$L/mat" --receipt-file "$L/r" --receipt-prefix "READ: " --verdict SOUND); is "gemini ok" 0 $?; a=" $(tr '\n' ' ' < "$ARGS")"
for flag in "--sandbox" "--model gemini-x" "--settings" "--print-timeout 12m"; do has "gemini passes $flag" " $flag " "$a"; done
j=$(cat "$L/out/g1.rules.json"); python3 -m json.tool "$L/out/g1.rules.json" > /dev/null; is "rules are valid JSON" 0 $?
for d in "command(*)" "write_file(*)" "mcp(*)" "read_file($HOME/.ssh)" "read_file($HOME/.claude.json)" "/private)" ".env.local)" "/app/.env)"; do has "rules deny $d" "$d" "${j#*deny}"; done
o=$(MODE=quota leg gemini g2 --model gemini-x); is "gemini quota fails" 1 $?; has "quota named" "quota reached" "$o"
o=$(leg gemini g3 --model claude-opus); is "claude in the gemini seat refused" 2 $?

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
