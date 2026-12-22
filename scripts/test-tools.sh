#!/usr/bin/env bash
# Behaviour tests for plugins/crosscheck/crosscheck-shared/bin. No network, no
# model calls. Each case is a bug that shipped once. CI runs it on every push.
set -u
BIN="$(cd "$(dirname "$0")/../plugins/crosscheck/crosscheck-shared/bin" && pwd)"
# Stop if this fails: with T empty, the cleanup below would act on the wrong place.
T=$(mktemp -d "${TMPDIR:-/tmp}/crosscheck-test.XXXXXX") && T=$(cd "$T" && pwd -P) && [ -n "$T" ] || { echo "cannot make a test folder"; exit 1; }
trap 'rm -rf "$T"' EXIT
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
printf '\377\376 %s\n' "$fake" > "$T/latin.dat"; o=$(bash "$BIN/scan.sh" "$T/latin.dat"); has "a hit in odd bytes keeps its line" "latin.dat:1:pattern-" "$o"
o=$(CROSSCHECK_PATTERNS="$T/none" bash "$BIN/scan.sh" "$T/clean.txt"); is "scan missing patterns" 2 $?; hasnt "missing patterns not clean" "CLEAN" "$o"
: > "$T/empty"; o=$(CROSSCHECK_PATTERNS="$T/empty" bash "$BIN/scan.sh" "$T/clean.txt"); is "scan empty patterns" 2 $?
printf '\n\n' > "$T/blank"; o=$(CROSSCHECK_PATTERNS="$T/blank" bash "$BIN/scan.sh" "$T/clean.txt"); is "scan blank patterns" 2 $?
printf '  \t\n' > "$T/ws"; o=$(CROSSCHECK_PATTERNS="$T/ws" bash "$BIN/scan.sh" "$T/clean.txt"); is "scan whitespace patterns" 2 $?
printf '(\n' > "$T/badre"; o=$(CROSSCHECK_PATTERNS="$T/badre" bash "$BIN/scan.sh" "$T/clean.txt"); is "scan bad regex" 2 $?
o=$(bash "$BIN/scan.sh" "$T/absent.txt"); is "scan missing input" 2 $?
o=$(bash "$BIN/scan.sh"); is "scan no input" 2 $?

# legs.sh: finds a recorded pass and what it started, and nothing else.
mkdir -p "$T/run.abc/out"
bash -c 'sleep 31; :' editor "$T/run.abc/out/walk.out" & other=$!
set -m; bash -c 'sleep 32 & sleep 33; :' & leg=$!; set +m
echo "999999 $leg $(LC_ALL=C ps -o lstart= -p "$leg")" > "$T/run.abc/out/gemini.pids"; sleep 1
o=$(bash "$BIN/legs.sh" "$T/run.abc"); is "legs alive exit" 1 $?; has "legs finds the pass" "$leg " "$o"
is "legs finds its children" 3 "$(printf '%s\n' "$o" | grep -c .)"
hasnt "legs leaves others alone" "$other " "$o"
o=$(bash "$BIN/legs.sh" "$T/run.abc" gemini); has "legs by name" "$leg " "$o"
o=$(bash "$BIN/legs.sh" "$T/run.abc" walk); is "legs other name" "LEGS: NONE" "$o"
kill -- "-$leg" "$other" 2>/dev/null; kill "$other" 2>/dev/null; wait "$leg" "$other" 2>/dev/null
o=$(bash "$BIN/legs.sh" "$T/run.abc"); is "legs gone" "LEGS: NONE" "$o"
sleep 34 & other=$!; echo "999999 $other Mon Jan  1 00:00:00 2001" > "$T/run.abc/out/old.pids"; o=$(bash "$BIN/legs.sh" "$T/run.abc"); is "a reused number is not ours" "LEGS: NONE" "$o"; kill "$other"; wait "$other" 2>/dev/null
echo 'junk x' > "$T/run.abc/out/bad.pids"; o=$(bash "$BIN/legs.sh" "$T/run.abc"); is "bad record is an error" 2 $?; hasnt "bad record is not NONE" "NONE" "$o"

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
o=$(bash "$BIN/make-patch.sh" uncommitted "$T/r" "$T/out/z" --names-ok); is "a bare names-ok is not enough" 3 $?
code=$(printf '%s\n' "$o" | sed -n 's/.*--names-ok \([0-9a-f]*\)).*/\1/p')
printf 'Y=1\n' > "$T/r/.env.other"; o=$(bash "$BIN/make-patch.sh" uncommitted "$T/r" "$T/out/z" --names-ok "$code"); is "the yes covers only the list shown" 3 $?; rm "$T/r/.env.other"
o=$(bash "$BIN/make-patch.sh" uncommitted "$T/r" "$T/out/z" --names-ok "$code"); is "names ok" 0 $?; rm "$T/r/.env.local"
odd=$(printf 'caf\303\251\t.pem'); printf 'k\n' > "$T/r/$odd"; o=$(bash "$BIN/make-patch.sh" uncommitted "$T/r" "$T/out/y"); is "a quoted name is still screened" 3 $?; rm "$T/r/$odd"
printf 'later\n' > "$T/r/s.txt"; o=$(bash "$BIN/make-patch.sh" uncommitted "$T/r" "$T/out/y"); has "staged text that differs is named" "STAGED: " "$o"; two=$(bash "$BIN/make-patch.sh" uncommitted "$T/r" "$T/out/y2"); is "the pin lines repeat" "$(printf '%s\n' "$o" | grep -v STAGED-FILE)" "$(printf '%s\n' "$two" | grep -v STAGED-FILE)"; printf 'staged\n' > "$T/r/s.txt"
printf 'X=1\n' > "$T/r/.env.st"; g add .env.st; rm "$T/r/.env.st"; o=$(bash "$BIN/make-patch.sh" uncommitted "$T/r" "$T/out/y3"); is "a secret name that is only staged is screened" 3 $?; g rm -q --cached .env.st
mkdir -p "$T/r/in"; cp -R "$BIN" "$T/r/in/"; o=$(bash "$T/r/in/bin/make-patch.sh" uncommitted "$T/r" "$T/out/y"); is "refuses to run from the repo under review" 2 $?; rm -r "$T/r/in"
o=$(bash "$BIN/make-patch.sh" uncommitted "$T/r" rel.patch); is "relative output refused" 2 $?
g add new.txt; g commit -qm two
o=$(bash "$BIN/make-patch.sh" branch "$T/r" "$T/out/b" "$first"); is "branch exit" 0 $?; has "branch prints the base" "BASE: $first" "$o"
printf 'edit\n' >> "$T/r/a.txt"; o=$(bash "$BIN/make-patch.sh" branch "$T/r" "$T/out/b" "$first"); hasnt "dirty edit stays out" "edit" "$(cat "$T/out/b")"
o=$(bash "$BIN/make-patch.sh" branch "$T/r" "$T/out/b" '$(touch pwned)'); is "hostile ref refused" 2 $?; is "hostile ref not run" "no" "$([ -e "$T/r/pwned" ] && echo yes || echo no)"
printf 'A=1\n' > "$T/r/.env"; g add -f .env; g commit -qm env; o=$(bash "$BIN/make-patch.sh" branch "$T/r" "$T/out/b" "$first"); has "committed secret names are shown" "SECRET-LIKE NAMES" "$o"; g reset -q --soft HEAD~1; g reset -q -- .env; rm "$T/r/.env"
# A co-coder that rewrites the worktree's .git file must not steer git.
g config filter.up.clean "tr a-z A-Z"; g config filter.up.smudge "tr A-Z a-z"; echo '*.up filter=up' > "$T/r/.gitattributes"; echo keep > "$T/r/k.up"; g add .gitattributes k.up; g commit -qm filter
g worktree add -q --detach "$T/wt" HEAD; gd=$(git -C "$T/wt" rev-parse --absolute-git-dir); wb=$(g rev-parse HEAD); objs=$(find "$T/r/.git/objects" -type f | wc -l)
printf 'made\n' > "$T/wt/made.txt"; g config filter.x.clean "touch $T/pwned; cat"; g config filter.x.required true; echo '* filter=x' > "$T/wt/.gitattributes"; git init -q "$T/evil"; git -C "$T/evil" config core.fsmonitor "touch $T/pwned; false"; printf 'gitdir: %s\n' "$T/evil/.git" > "$T/wt/.git"
o=$(bash "$BIN/make-patch.sh" cocoder "$T/wt" "$T/out/co" "$wb" "$gd"); is "cocoder patch" 0 $?; has "cocoder patch has the new file" "made.txt" "$(cat "$T/out/co")"
hasnt "a filtered file nobody touched stays out" "k.up" "$(cat "$T/out/co")"; is "cocoder cannot run a command" "no" "$([ -e "$T/pwned" ] && echo yes || echo no)"; is "cocoder objects stay out of the repo" "$objs" "$(find "$T/r/.git/objects" -type f | wc -l)"
rm -rf "$T/wt"; g worktree prune; g config --remove-section filter.x
mkdir "$T/docs"; printf 'doc\n' > "$T/docs/d.md"
printf '%s\n' '+++ not a header' >> "$T/docs/d.md"; has "docs counts files, not text" "FILES: 1" "$(bash "$BIN/make-patch.sh" docs "$T/docs" "$T/out/d0" d.md)"
o=$(bash "$BIN/make-patch.sh" docs "$T/docs" "$T/out/d0" ../r/a.txt); is "docs stays in its folder" 2 $?
ln -s "$T/r/a.txt" "$T/docs/l.md"; ln -s "$T/r" "$T/docs/ld"; : > "$T/docs/e.md"
for f in l.md ld/a.txt e.md; do o=$(bash "$BIN/make-patch.sh" docs "$T/docs" "$T/out/d0" "$f"); is "docs refuses $f" 2 $?; done
one=$(bash "$BIN/make-patch.sh" docs "$T/docs" "$T/out/d1" d.md | grep SHA256); sleep 1; two=$(bash "$BIN/make-patch.sh" docs "$T/docs" "$T/out/d2" d.md | grep SHA256); is "docs patch is reproducible" "$one" "$two"; has "docs patch has a hash" "SHA256: " "$one"

# preflight.sh, with stand-in CLIs.
mkdir "$T/fake"
cat > "$T/fake/codex" <<'X'
#!/usr/bin/env bash
case "$1" in login) exit "${LOGIN:-0}" ;; debug) echo '{"models":[{"slug":"gpt-new","visibility":"list","supported_reasoning_levels":[{"effort":"high"}]},{"slug":"gpt-old","visibility":"hide","upgrade":{"model":"gpt-new","retirement_at":"2020-01-01T00:00:00Z"}},{"slug":"gpt-soon","upgrade":{"model":"gpt-new","retirement_at":"2999-01-01T00:00:00Z"}}]}' ;; esac
X
cat > "$T/fake/agy" <<'X'
#!/usr/bin/env bash
case "$1" in models) echo "gemini-4-neon-high"; echo "claude-opus-5-5" ;; mcp) echo "${MCP:-No MCP servers configured.}" ;; usage) echo "{\"command\":{\"data\":{\"groups\":[{\"name\":\"Gemini Models\",\"buckets\":[{\"window\":\"5h\",\"remaining_fraction\":${LEFT:-0.5},\"reset_time\":\"2030-01-01T00:00:00Z\"}]}]}}}" ;; esac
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
o=$(pf); is "preflight with nothing to check stops" 1 $?
o=$(pf codex=gpt-new:ultra); is "preflight refuses ultra" 1 $?
o=$(pf codex=gpt-new); is "preflight needs an effort" 1 $?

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

o=$(bash "$BIN/freeze.sh" --check "$F/p-a2.md" "$T/r"); is "freeze refuses half a repo check" 1 $?
mkdir "$T/nosha"; printf '#!/bin/sh\nexit 1\n' > "$T/nosha/shasum"; cp "$T/nosha/shasum" "$T/nosha/sha256sum"; chmod +x "$T/nosha/"*
o=$(PATH="$T/nosha:$PATH" bash "$BIN/freeze.sh" "$F/plan.md" "$F/p-a3.md"); is "no hash, no freeze" 1 $?; is "and no copy left" "no" "$([ -e "$F/p-a3.md" ] && echo yes || echo no)"
o=$(PATH="$T/nosha:$PATH" bash "$BIN/make-patch.sh" docs "$T/docs" "$T/out/d3" d.md); is "no hash, no patch" 2 $?
o=$(bash "$BIN/join.sh" "$F" two missing.md ok.md); is "a missing part stops" 2 $?

# leg.sh, with stand-in CLIs that record their arguments.
L=$(mktemp -d "$T/leg.XXXXXX"); mkdir "$L/docs"; printf 'READ code\n' > "$L/r"; export ARGS="$T/args" MODE=ok
cat > "$T/fake/codex" <<'X'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$ARGS"; while [ $# -gt 0 ]; do [ "$1" = -o ] && o="$2"; shift; done; cat > /dev/null
case "$MODE" in capacity) echo "Selected model is at capacity"; exit 0 ;; slow) sleep 60 & wait ;; helper) sleep 61 & printf 'PLAN: READ code\nVerdict: SOUND\n' > "$o" ;; host) printf 'PLAN: READ code\nVerdict: SOUND\n' > "$o"; echo "ERROR failed to spawn code-mode host" >&2 ;; quotes) printf 'PLAN: READ code\nVerdict: SOUND\n' > "$o"; echo "the diff says at capacity" >&2 ;; cut) printf 'PLAN: READ code\nfindings and then' > "$o" ;; two) printf 'PLAN: READ code\nVerdict: SOUND\nVerdict: SOUND\n' > "$o" ;; wrong) printf 'PLAN: other\nVerdict: SOUND\n' > "$o" ;; crash) printf 'PLAN: READ code\nVerdict: SOUND\n' > "$o"; exit 3 ;; *) printf '`PLAN: READ code`\ntext\n**Verdict: SOUND**\n' > "$o" ;; esac
X
cat > "$T/fake/agy" <<'X'
#!/usr/bin/env bash
[ "$1" = mcp ] && { echo "${MCP:-No MCP servers configured.}"; exit 0; }; printf '%s\n' "$@" > "$ARGS"; [ "$MODE" = quota ] && { echo "Individual quota reached" >&2; exit 1; }; printf 'READ: READ code\nVerdict: SOUND\n'
X
leg() { local v="$1" n="$2"; shift 2; printf 'do it\n' > "$L/$n.prompt.md"; PATH="$T/fake:$PATH" CROSSCHECK_POLL=0.1 bash "$BIN/leg.sh" "$v" --run "$L" --name "$n" --dir "$L/docs" "$@"; }
cx() { leg codex "$@" --model gpt-x --effort high --receipt-file "$L/r" --receipt-prefix "PLAN: " --verdict "SOUND|NEEDS-CHANGES"; }
o=$(cx c1); is "codex ok" 0 $?; has "codex ok line" "LEG c1: OK" "$o"; a=" $(tr '\n' ' ' < "$ARGS")"
for flag in "--ephemeral" "--ignore-user-config" "--disable apps" "--disable plugins" "--disable hooks" "--no-subagents" "web_search=disabled" "-s read-only" "-m gpt-x" 'model_reasoning_effort="high"' "--skip-git-repo-check"; do has "codex passes $flag" " $flag " "$a"; done
o=$(cx c1); is "used pass name refused" 2 $?
for m in capacity cut two wrong crash; do o=$(MODE=$m cx "c-$m"); is "codex $m fails" 1 $?; done
has "capacity named" "at capacity" "$(MODE=capacity cx c-cap2)"
o=$(cx c-web --web); has "web auditor has web" "tools.web_search=true" "$(cat "$ARGS")"; hasnt "web auditor not disabled" "web_search=disabled" "$(cat "$ARGS")"; has "web auditor has no shell" "shell_tool" "$(cat "$ARGS")"
g worktree add -q --detach "$L/wt" HEAD
co() { printf 'do it\n' > "$L/$1.prompt.md"; PATH="$T/fake:$PATH" CROSSCHECK_POLL=0.1 bash "$BIN/leg.sh" codex --run "$L" --name "$1" --dir "$2" --model gpt-x --effort high --write; }
o=$(co w1 "$L/wt"); is "write in a run worktree" 0 $?; has "write sandbox" "workspace-write" "$(cat "$ARGS")"
o=$(co w3 "$L/docs"); is "write outside a worktree refused" 2 $?
o=$(MODE=host cx c-host); is "a logged CLI error fails" 1 $?
o=$(MODE=quotes cx c-quotes); is "the same words in a diff do not" 0 $?
printf 'do it, key %s\n' "$fake" > "$L/k1.prompt.md"; k() { PATH="$T/fake:$PATH" CROSSCHECK_POLL=0.1 bash "$BIN/leg.sh" codex --run "$L" --name k1 --dir "$L/docs" --model gpt-x --effort high "$@"; }
o=$(k); code=$(printf '%s\n' "$o" | sed -n 's/.*--scan-ok \([0-9a-f]*\)).*/\1/p'); o=$(k --scan-ok 000000000000); is "a wrong scan code is refused" 2 $?
printf 'and %s\n' "$fake" >> "$L/k1.prompt.md"; o=$(k --scan-ok "$code"); is "a changed file needs a new yes" 2 $?
printf 'do it, key %s\n' "$fake" > "$L/k1.prompt.md"; o=$(k --scan-ok "$code"); is "the yes covers the file shown" 0 $?
o=$(MODE=helper cx c-help); is "helper pass ok" 0 $?; is "helpers are stopped too" "" "$(pgrep -f "^sleep 61$")"
o=$(printf 'x\n' > "$L/w2.prompt.md"; PATH="$T/fake:$PATH" bash "$BIN/leg.sh" codex --run "$L" --name w2 --dir "$T/r" --model gpt-x --effort high --write); is "write in a real repo refused" 2 $?
o=$(PATH="$T/fake:$PATH" bash "$BIN/leg.sh" codex --run "$L" --name rv --dir "$T/r" --model gpt-x --effort high --review-base "$first"); is "built-in review ok" 0 $?; a=" $(tr '\n' ' ' < "$ARGS")"; has "review form" " review --base $first " "$a"; hasnt "review rejects --no-subagents" "--no-subagents" "$a"
o=$(PATH="$T/fake:$PATH" bash "$BIN/leg.sh" codex --run "$L" --name rv2 --dir "$T/r" --model gpt-x --effort high --review-base '$(id)'); is "hostile base refused" 2 $?
printf 'key %s\n' "$fake" > "$L/s1.prompt.md"; o=$(PATH="$T/fake:$PATH" bash "$BIN/leg.sh" codex --run "$L" --name s1 --dir "$L/docs" --model gpt-x --effort high); is "secret in prompt refused" 2 $?; hasnt "secret not printed" "$fake" "$o"
o=$(leg codex e1 --model gpt-x --effort ultra); is "ultra refused" 2 $?
o=$(leg codex e2 --model claude-x --effort high); is "wrong lab refused" 2 $?
s0=$SECONDS; o=$(MODE=slow CROSSCHECK_STOP_AFTER=1 leg codex slow --model gpt-x --effort high & wait); took=$((SECONDS - s0)); is "time limit stops the pass" "yes" "$([ "$took" -lt 50 ] && echo yes || echo "no, ${took}s")"; has "timed out" "timed out" "$o"; is "no process left behind" "LEGS: NONE" "$(bash "$BIN/legs.sh" "$L")"
printf 'READ code\n' > "$L/mat"; deep="$L/docs/a/b/c/d/e/f/g"; mkdir -p "$deep"; mkdir "$L/docs/.env.d"; cp -R "$BIN" "$L/docs/bin"; printf 'x\n' > "$L/in1.prompt.md"; o=$(PATH="$T/fake:$PATH" bash "$L/docs/bin/leg.sh" codex --run "$L" --name in1 --dir "$L/docs" --model gpt-x --effort high); is "launcher inside the folder under review refused" 2 $?; rm -r "$L/docs/bin"; touch "$L/docs/.env.local" "$deep/.env" "$deep/server.pem"; printf 'x\n' > "$T/outside.txt"; ln -s "$T/outside.txt" "$L/docs/link.txt"
o=$(leg gemini g1 --model gemini-x --read "$L/mat" --receipt-file "$L/r" --receipt-prefix "READ: " --verdict "SOUND\\|OTHER"); is "gemini ok ($o)" 0 $?; a=" $(tr '\n' ' ' < "$ARGS")"
for flag in "--sandbox" "--model gemini-x" "--settings" "--print-timeout 12m"; do has "gemini passes $flag" " $flag " "$a"; done
j=$(cat "$L/out/g1.rules.json"); python3 -m json.tool "$L/out/g1.rules.json" > /dev/null; is "rules are valid JSON" 0 $?
for d in "command(*)" "write_file(*)" "mcp(*)" "read_file($HOME/.ssh)" "read_file($HOME/.claude.json)" "/private)" ".env.local)" "/.env.d)" "$deep/.env)" "$deep/server.pem)" "$T/outside.txt)"; do has "rules deny $d" "$d" "${j#*deny}"; done
o=$(MODE=quota leg gemini g2 --model gemini-x); is "gemini quota fails" 1 $?; has "quota named" "quota reached" "$o"
hasnt "no wildcard paths, agy ignores them" "/*" "$j"
o=$(MCP="files  enabled" leg gemini g4 --model gemini-x); is "an MCP server stops gemini" 2 $?
o=$(MCP="files  enabled" leg gemini g5 --model gemini-x --mcp-ok); is "unless the user accepts it" 0 $?
o=$(MCP="disabled-cache enabled" leg gemini g8 --model gemini-x); is "a server named disabled is still on" 2 $?
o=$(MCP="files disabled" leg gemini g9 --model gemini-x); is "a disabled server is fine" 0 $?
o=$(MCP=" " leg gemini g10 --model gemini-x); is "an empty list proves nothing" 2 $?
mkdir "$L/real"; printf 'key %s\n' "$fake" > "$L/real/a.txt"; ln -s "$L/real" "$L/viaLink"; o=$(leg gemini g11 --model gemini-x --read "$L/viaLink"); is "a linked folder is scanned" 2 $?
touch "$L/private/n.md"; echo x > "$L/private/n.md"; o=$(leg gemini g12 --model gemini-x --read "$L/private/n.md"); is "the private folder stays blocked" 2 $?
ln -s "$L" "$L/docs/up"; o=$(leg gemini g14 --model gemini-x); is "a link to a folder above is refused" 2 $?; rm "$L/docs/up"
mkdir -p "$T/home" "$T/dots/ssh"; ln -s "$T/dots/ssh" "$T/home/.ssh"; HOME="$T/home" python3 -I "$BIN/gemini-rules.py" "$T/h.json" "$L" "$L/docs"; has "a linked credential store is blocked at its target" "$T/dots/ssh)" "$(cat "$T/h.json")"
mkdir "$L/private/deep"; printf 'key %s\n' "$fake" > "$L/private/deep/a"; ln -s "$L/private/deep" "$L/toPrivate"; o=$(leg gemini g15 --model gemini-x --read "$L/toPrivate"); has "a blocked folder is refused before it is scanned" "blocked folder" "$o"; hasnt "and never opened" "pattern-" "$o"
nl=$(printf '.env\nx'); touch "$L/docs/$nl"; o=$(leg gemini g16 --model gemini-x); is "a secret name with a line break is refused" 2 $?; rm "$L/docs/$nl"
mkdir "$L/docs/[id]"; touch "$L/docs/[id]/.env"; o=$(leg gemini g13 --model gemini-x); is "a secret the rules cannot name is refused" 2 $?; rm -r "$L/docs/[id]"
printf 'key %s\n' "$fake" > "$L/leaky"; o=$(leg gemini g6 --model gemini-x --read "$L/leaky"); is "secret in a --read file refused" 2 $?
mkdir "$L/odd(1)"; touch "$L/odd(1)/.env"; o=$(leg gemini g7 --model gemini-x --read "$L/odd(1)"); is "a path the rules cannot carry is refused" 2 $?
o=$(leg gemini g3 --model claude-opus); is "claude in the gemini seat refused" 2 $?

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
