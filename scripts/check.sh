#!/usr/bin/env bash
# Repository invariants. Run locally before a release; CI runs it on every push.
# Each check exists because the thing it guards has broken before.
set -euo pipefail
cd "$(dirname "$0")/.."

fail=0
err() { echo "FAIL: $*"; fail=1; }

SKILLS=plugins/crosscheck/skills
PLUGIN=plugins/crosscheck/.claude-plugin/plugin.json

# 1. Manifests are valid JSON.
for f in .claude-plugin/marketplace.json "$PLUGIN"; do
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

# 2b. Frontmatter is YAML a strict parser accepts: a description holding ": "
#     must be quoted. A double-quoted JSON string is also valid YAML.
for f in "$SKILLS"/*/SKILL.md; do
  sed -n 's/^description: //p' "$f" | head -1 | python3 -c 'import json,sys; d=json.loads(sys.stdin.read()); sys.exit(0 if isinstance(d, str) and 0 < len(d) <= 1024 else 1)' 2>/dev/null \
    || err "$f: description must be one double-quoted line of at most 1024 characters"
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
         if f.is_file() and not f.is_symlink() and ".git" not in f.parts
         and f.suffix in {".md", ".sh", ".py", ".json", ".yml", ".yaml"}]
hits = [f"{f}:{n}" for f in files
        for n, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1) if chr(0x2014) in line]
if hits: print("\n".join(hits[:5]))
sys.exit(1 if hits else 0)
PY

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

# 9. Outside models are launched by bin/leg.sh and nothing else, so no
#    instruction file carries a raw launch command that could lose a flag.
#    Checked inside code fences; prose may name the tools.
bad=$(for f in $INSTR; do awk -v f="$f" '
  /^[[:space:]]*```/ { fence = !fence; next }
  fence && /(^|[[:space:];&|(])(codex[[:space:]]+(exec|review)|agy[[:space:]]+-)/ { print f ":" FNR }' "$f"; done)
[ -z "$bad" ] || { echo "$bad"; err "raw codex or agy launch outside bin/leg.sh"; }

# 10. leg.sh keeps every isolation flag. The behaviour tests check them on the
#     launched command too; this catches a deletion with a plain message.
LEG="$SHARED/bin/leg.sh"; RULES="$SHARED/bin/gemini-rules.py"
for flag in '--ephemeral' '--ignore-user-config' '--disable apps' '--disable plugins' '--disable hooks' \
            '--no-subagents' 'web_search=disabled' '-s read-only' '--sandbox --model' '--settings' \
            'command(*)' 'write_file(*)' 'mcp(*)'; do
  grep -qF -- "$flag" "$LEG" "$RULES" || err "the launcher lost $flag"
done

# 11. Only options.md names outside models, so a new release is one edit.
bad=$(grep -nE 'gpt-[0-9]|gemini-([0-9]|helium|carbon|neon)' $INSTR | grep -v "^$SHARED/options.md:" | cut -d: -f1,2 || true)
[ -z "$bad" ] || { echo "$bad"; err "model id outside options.md"; }

# 12. Known stale strings in instruction files.
bad=$(grep -nE 'Fable 5\.[12]|Opus 5\.5|gemini-4-argon|gemini-3\.8-flash|receipt\.schema|grep_search|read_url|PowerShell table' $INSTR "$SHARED"/prompts/*.md | cut -d: -f1,2 | grep -v '/WHY.md:' || true)
[ -z "$bad" ] || { echo "$bad"; err "stale string"; }

# 13. Every shared file a SKILL.md names by relative path exists, and every
#     prompt template a skill or shared file names exists.
for f in $(find "$SKILLS" -name SKILL.md); do
  for rel in $(grep -oE '\.\./\.\./crosscheck-shared/[A-Za-z0-9_./-]+' "$f" | sed 's|^\.\./\.\./crosscheck-shared/||; s|[.]$||' | sort -u); do
    [ -e "$SHARED/$rel" ] || err "$f names ../../crosscheck-shared/$rel, which does not exist"
  done
  grep -q '\.\./\.\./crosscheck-shared/gate\.md' "$f" || err "$f does not read ../../crosscheck-shared/gate.md first"
done
for name in $(grep -ohE '[A-Za-z0-9_.<>-]+\.md' $INSTR | sort -u); do
  case "$name" in
    *"<"*|*">"*|[A-Z]*|SKILL.md|README.md) continue ;;
    plan.md|plan-approved.md|ask.md|ask.src.md|ask-claude.md|ledger.md|state.md|brief.md|brief.src.md|pack.md|pack.src.md|public.md|public.src.md|public-[0-9].md|public-[0-9].src.md|findings.md|*.disputes.md) continue ;; # run-folder files
    claude.md|x-claude.md|x-codex*.md|x-gemini*.md|codex.*.md|gemini.*.md|sr-codex.md|sr-gemini.md|*.head.md|*.brief.md|*.lens.md|*.prompt.md) continue ;;
    .head.md|.close.md|frozen.md|source.md|standing-risks.example.md|head.md|close.md|prompt.md|src.md|lens.md|YYYY-MM-DD-*) continue ;;
  esac
  [ -e "$SHARED/$name" ] || [ -e "$SHARED/prompts/$name" ] || err "$name is named but is neither a shared file nor a template"
done
for f in "$SHARED"/prompts/*.md; do
  grep -qF "$(basename "$f")" $INSTR || err "$f is used by no skill"
done
for s in $(grep -ohE '\b[a-z-]+\.sh\b' $INSTR | sort -u); do
  [ -e "$SHARED/bin/$s" ] || [ -e "scripts/$s" ] || err "$s is named but does not exist"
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
    if not f.is_file() or f.is_symlink() or ".git" in f.parts or f.name == "LICENSE" or f.as_posix() == "scripts/check.sh":
        continue
    if f.suffix not in {".md", ".sh", ".py", ".json", ".yml", ".yaml", ".txt"}:
        continue
    for n, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
        line = line.replace("SameerKhan/", "").replace("SameerKhan%2F", "")
        if f.suffix == ".json" and re.search(r'"name": "Sameer Ahmed Khan"', line):
            continue
        if pat.search(line):
            hits.append(f"{f}:{n}")
if hits: print("\n".join(hits[:10]))
sys.exit(1 if hits else 0)
PY2

if [ "$fail" -ne 0 ]; then exit 1; fi
echo "all checks passed"
