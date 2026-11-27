#!/usr/bin/env bash
# Repository invariants. Run locally before a release; CI runs it on every push.
# Each check exists because the thing it guards has broken before.
set -euo pipefail
cd "$(dirname "$0")/.."

fail=0
err() { echo "FAIL: $*"; fail=1; }

SKILLS=plugins/crosscheck/skills
PLUGIN=plugins/crosscheck/.claude-plugin/plugin.json

# 1. Manifests and the receipt schema are valid JSON.
for f in .claude-plugin/marketplace.json "$PLUGIN" "$SKILLS"/*/*.json; do
  python3 -m json.tool "$f" >/dev/null 2>&1 || err "invalid JSON: $f"
done

# 2. Every skill's frontmatter name matches its directory, and every skill
#    is named in the README and in both manifest descriptions.
for dir in "$SKILLS"/*/; do
  skill=$(basename "$dir")
  name=$(sed -n 's/^name: *//p' "$dir/SKILL.md" | head -1)
  [ "$name" = "$skill" ] || err "$skill/SKILL.md frontmatter name is '$name'"
  grep -q "/$skill" README.md || err "README does not mention /$skill"
  grep -q "/$skill" "$PLUGIN" || err "plugin.json description omits /$skill"
  grep -q "/$skill" .claude-plugin/marketplace.json || err "marketplace.json description omits /$skill"
done

# 3. The plugin version has a CHANGELOG entry, and it is the newest one.
version=$(python3 -c "import json;print(json.load(open('$PLUGIN'))['version'])")
top=$(sed -n 's/^## \([0-9][0-9.]*\) .*/\1/p' CHANGELOG.md | head -1)
[ "$version" = "$top" ] || err "plugin.json is $version but the newest CHANGELOG entry is $top"

# 4. No em-dashes in any published text file (house style).
#    (Python, not grep: bash 3.2 on macOS lacks \u escapes in $'...'.)
python3 - "$SKILLS" <<'PY' || err "em-dash found"
import pathlib, sys
files = [f for f in sorted(pathlib.Path(".").rglob("*"))
         if f.is_file() and ".git" not in f.parts
         and f.suffix in {".md", ".sh", ".json", ".yml", ".yaml"}]
hits = [f"{f}:{n}" for f in files
        for n, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1) if chr(0x2014) in line]
if hits: print("\n".join(hits[:5]))
sys.exit(1 if hits else 0)
PY

# 5. Every `codex exec` command line closes or feeds stdin. Without it a
#    background run waits for EOF forever (codex-cli 0.146). Checks lines
#    that start with `codex exec` or `cd ... && codex exec` inside the
#    skills; prose mentions are ignored.
bad=$(grep -rnE '^[[:space:]]*(cd [^&]*&& )?codex exec ' "$SKILLS" | grep -vE '< ' || true)
[ -z "$bad" ] || { echo "$bad"; err "codex exec command without stdin closed (add < /dev/null)"; }

# 6. Every `git reset --pathspec-from-file` is guarded against an empty
#    list, which would unstage the whole index.
bad=$(grep -rnE '^[[:space:]]*git reset .*--pathspec-from-file' "$SKILLS" || true)
[ -z "$bad" ] || { echo "$bad"; err "unguarded git reset --pathspec-from-file"; }

SHARED=plugins/crosscheck/crosscheck-shared
# Files that carry instructions: every SKILL.md and every shared .md.
INSTR=$(find "$SKILLS" -name SKILL.md; find "$SHARED" -name '*.md')

# 7. The shared folder exists and holds no SKILL.md (the loader must not
#    list it as a skill); it sits beside skills/, not inside it.
[ -d "$SHARED" ] || err "missing $SHARED"
[ -z "$(find "$SHARED" -name SKILL.md)" ] || err "$SHARED must not contain a SKILL.md"

# 8. Balanced code fences in every instruction file.
for f in $INSTR; do
  n=$(grep -c '^[[:space:]]*```' "$f" || true)
  [ $((n % 2)) -eq 0 ] || err "$f: unbalanced code fences ($n)"
done

# 9. No prompt text inside double quotes: agy takes -p "$(cat <file>)" only
#    (the fixed one-line preflight probe is the one exception), and codex
#    exec never takes a quoted prompt argument. Backticks or $(...) in a
#    quoted prompt would run in the shell and their output go to the vendor.
bad=$(grep -nE 'agy [^`]*-p "' $INSTR | grep -vE -- '-p "\$\(cat |Reply with exactly: OK' || true)
[ -z "$bad" ] || { echo "$bad"; err "agy prompt passed inside double quotes"; }
bad=$(grep -nE 'codex exec[^`]*"<(prompt|spec|subtask spec)>"' $INSTR || true)
[ -z "$bad" ] || { echo "$bad"; err "codex exec with a quoted prompt argument"; }

# 10. Every codex exec command line (shared files too) is config-isolated,
#     sandboxed and has stdin closed or fed.
CX=$(grep -nE '^[[:space:]]*(cd [^&]*&& )?(umask 077 && )?codex exec ' $INSTR || true)
bad=$(printf '%s\n' "$CX" | grep . | grep -v -- '--ignore-user-config' || true)
[ -z "$bad" ] || { echo "$bad"; err "codex exec without --ignore-user-config"; }
bad=$(printf '%s\n' "$CX" | grep . | grep -v -- '--ephemeral' || true)
[ -z "$bad" ] || { echo "$bad"; err "codex exec without --ephemeral"; }
bad=$(printf '%s\n' "$CX" | grep . | grep -vE -- '-s read-only|--sandbox workspace-write' || true)
[ -z "$bad" ] || { echo "$bad"; err "codex exec without a sandbox flag"; }
bad=$(printf '%s\n' "$CX" | grep . | grep -vE -- '< /dev/null|- < ' || true)
[ -z "$bad" ] || { echo "$bad"; err "codex exec with stdin left open"; }

# 11. Every agy launch line is sandboxed and names a model.
AG=$(grep -nE '^[[:space:]]*(cd [^&]*&& )?(umask 077 && )?agy ' $INSTR || true)
bad=$(printf '%s\n' "$AG" | grep . | grep -v -- '--sandbox' || true)
[ -z "$bad" ] || { echo "$bad"; err "agy without --sandbox"; }
bad=$(printf '%s\n' "$AG" | grep . | grep -v -- '--model' || true)
[ -z "$bad" ] || { echo "$bad"; err "agy without --model"; }

# 12. Known stale strings in instruction files.
bad=$(grep -nE 'Fable 5\.1|previously `gemini-4-argon-high`|Flat MRR' $INSTR || true)
[ -z "$bad" ] || { echo "$bad"; err "stale string"; }

# 13. Every shared file a SKILL.md names by relative path exists, and every
#     prompt template a skill or shared file names exists.
for f in $(find "$SKILLS" -name SKILL.md); do
  for rel in $(grep -oE '\.\./\.\./crosscheck-shared/[A-Za-z0-9_./-]+' "$f" | sed 's|^\.\./\.\./crosscheck-shared/||; s|[.]$||' | sort -u); do
    [ -e "$SHARED/$rel" ] || err "$f names ../../crosscheck-shared/$rel, which does not exist"
  done
  grep -q '\.\./\.\./crosscheck-shared/gate\.md' "$f" || err "$f does not read ../../crosscheck-shared/gate.md first"
done
for name in $(grep -ohE '`(plan|review|decide|strategy|research|gemini|standing|probe)[a-z0-9-]*\.md`' $INSTR | tr -d '`' | sort -u); do
  case "$name" in plan.md|plan-approved.md|gemini-schema-prompt.md) continue ;; esac  # run-folder files, not templates
  [ -e "$SHARED/prompts/$name" ] || err "prompt template $name is named but missing from $SHARED/prompts/"
done

# 14. Published text is generic: no personal paths, names, company or repo
#     names, or pinned private model ids. Exempt: LICENSE and the manifest
#     author fields (copyright and authorship), the GitHub slug, and this
#     script (which must spell the patterns).
python3 - <<'PY2' || err "personal string in published text"
import pathlib, re, sys
pat = re.compile(r"/Users/|Sameer|Social Champ|\bchamp\b|gpt-5\.6-sol", re.I)
hits = []
for f in sorted(pathlib.Path(".").rglob("*")):
    if not f.is_file() or ".git" in f.parts or f.name == "LICENSE" or f.as_posix() == "scripts/check.sh":
        continue
    if f.suffix not in {".md", ".sh", ".json", ".yml", ".yaml", ".txt"}:
        continue
    for n, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
        line = line.replace("SameerKhan/", "")
        if f.suffix == ".json" and re.search(r'"name": "Sameer Ahmed Khan"', line):
            continue
        if pat.search(line):
            hits.append(f"{f}:{n}: {line.strip()[:80]}")
if hits: print("\n".join(hits[:10]))
sys.exit(1 if hits else 0)
PY2

if [ "$fail" -ne 0 ]; then exit 1; fi
echo "all checks passed"
