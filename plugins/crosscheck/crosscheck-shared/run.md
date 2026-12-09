# Run plumbing: folder, paths, background legs, pinning, secret scan, cleanup, pauses, run log

## Placeholders and shell state

Commands in the crosscheck skills use placeholders that Claude replaces
with literal text in every command: `<shared dir>` (the absolute path of
this folder, resolved as the skill's first step says), `<run folder>`,
`<repo root>`, `<base>`, `<trunk>`, `<dir>` (the directory a leg runs
from), `<name>` (a pass's file stem), `<K>` (attempt), `<V>` (plan
version), `<lens>` (`A` or `B`), `<gemini-seat>` (the model the Gemini
preflight chose), `<slug>` (a short run name: lowercase letters, digits,
hyphens).

Commands run from the target repo, so a path relative to a skill's
directory would resolve against the repo: always write the resolved
absolute `<shared dir>` path.

**Shell variables do not survive between Bash calls** in most agent
harnesses. Never set a variable in one call and use it in another. A
variable may be set and used inside one command, or inside one code block
run as a single Bash call.

## Cross-platform: the snippets are bash/zsh

On Windows (PowerShell) several forms break outright. Detect the shell and
translate with this table; don't paste the bash form and hope. The rows
marked untested have not been run on Windows.

| bash/zsh | PowerShell |
|---|---|
| `mktemp -d "<dir>/<skill>.XXXXXX"` (the run folder) | `New-Item -ItemType Directory -Path (Join-Path $env:TEMP ("<skill>." + [guid]::NewGuid().ToString('N')))` |
| `mktemp` (a single file) | `(New-TemporaryFile).FullName` |
| `umask 077 && ...` | no equivalent: keep the run folder under your own `%TEMP%`, whose ACL is per user |
| `cmd - < prompt.md` | `Get-Content prompt.md -Raw \| cmd -` (PowerShell **reserves `<`** and errors on it) |
| `codex exec ... < /dev/null` | `$null \| codex exec ...` (closes stdin; untested) |
| `-p "$(cat <file>)"` | `-p (Get-Content <file> -Raw)` |
| `cat a b > c` | `Get-Content a, b -Raw \| Set-Content c` |
| `tail -n +2 plan.md` | `Get-Content plan.md \| Select-Object -Skip 1` |
| `head -1 <file>` | `Get-Content <file> -TotalCount 1` |
| `chmod 444 <file>` | `Set-ItemProperty <file> -Name IsReadOnly -Value $true` |
| `openssl rand -hex 4` | `-join (1..4 \| ForEach-Object { '{0:x2}' -f (Get-Random -Maximum 256) })` |
| `shasum -a 256 <file>` | `Get-FileHash -Algorithm SHA256 <file>` |
| `GIT_INDEX_FILE="<idx>" git ...` | `$env:GIT_INDEX_FILE = '<idx>'; git ...; Remove-Item Env:GIT_INDEX_FILE` |
| `diff -u /dev/null <file>` | `git diff --no-index -- NUL <file>` (git's own diff, no repo needed; exits 1 when the files differ, which is expected) |
| `grep -c '<FILL:' <file> \|\| true` | `(Select-String -Path <file> -SimpleMatch '<FILL:').Count` |
| `grep -c '^diff --git' <file>` | `(Select-String -Path <file> -Pattern '^diff --git' -CaseSensitive).Count` |
| the secret scan (below) | the PowerShell form below it |
| the `ps` stop check (below) | `Get-CimInstance Win32_Process \| Where-Object { $_.CommandLine -like '*<run folder>*' } \| Select-Object ProcessId, Name` (untested) |
| `kill <pid>` | `Stop-Process -Id <pid>` |
| `rm -rf "<run folder>" && test ! -e "<run folder>" && echo GONE` | `Remove-Item -Recurse -Force '<run folder>'; if (-not (Test-Path '<run folder>')) { 'GONE' }` |
| `mkdir -p <dir>` | `New-Item -ItemType Directory -Force -Path <dir>` |
| `ls -l <dir> 2>/dev/null \|\| echo "nothing paused"` | `Get-ChildItem <dir> -ErrorAction SilentlyContinue` (no output = nothing paused) |
| `printf '%s\n' '<line>' >> <file>` | `Add-Content -Path <file> -Value '<line>'` |
| `~/.codex/config.toml` | `$env:USERPROFILE\.codex\config.toml` (or `$env:CODEX_HOME\config.toml`; `CODEX_HOME` is the directory) |

`codex` and `agy` are on PATH on Windows when installed normally; the
`~/.local/bin/agy` fallback and the `codex-code-mode-host` symlink trap are
macOS and Linux only. Every CLI flag and the merge logic are identical on
every platform.

## The run folder

One per run, created before any file is written. If the agent names a
session scratchpad directory, use it:

```bash
umask 077 && mktemp -d "<scratchpad>/<skill>.XXXXXX"
```

Otherwise the system temp directory:
`umask 077 && mktemp -d "${TMPDIR:-/tmp}/<skill>.XXXXXX"`.

The printed path is `<run folder>` from then on. `mktemp -d` makes it mode
700. (BSD/macOS `mktemp -t foo.XXXXXX` treats its argument as a prefix and
keeps the literal `XXXXXX`; the form above, with an explicit template, is
portable.) Then check it is not inside a git work tree; this must fail:

```bash
git -C "<run folder>" rev-parse --is-inside-work-tree
```

- Every working file of the run (patch, prompts, plan snapshots, briefs,
  packs, ledgers, leg outputs and logs, the Claude leg's findings) lives in
  the run folder, never in a repo, except a run-log file the user named.
  Names are fixed per attempt (`a<K>-codex-A.out`, `.log`, `.prompt.md`);
  an attempt number is never reused, so a failed attempt cannot leave an
  older output that looks valid.
- `umask 077 &&` begins every command that writes a file. Files written
  with the agent's own file-writing tool get the default mode; the 700
  folder protects them.
- `cd "<repo root>" &&` begins every git, codex and agy command run against
  a repo. A leg that must not see the repo runs from its own empty leg
  directory, named in the skill.
- **Document review with no repo:** stage only the documents and their
  source of truth in the run folder, use the run folder as `<repo root>`
  and `none` as `<base>`, skip every git command except the check above,
  add `--skip-git-repo-check` to codex, and re-check citations against the
  staged files.

## Background legs

Launch each external pass as its own shell call in the background (Claude
Code: `run_in_background: true`), and note the task id the tool returns
for that pass. Output goes to files (`-o`, `>`), never to the task's
console, so nothing surfaces before the Claude leg is written. Do not open
any external output until the skill's blind Claude step is on disk.

**Stop rule.** A pass still running after **30 minutes** (Codex has no
timeout of its own) is stopped with TaskStop on its own task id, then
confirmed gone:

```bash
ps -Ao pid,etime,%cpu,command | grep -F "<run folder>" | grep -v grep
```

No output = gone. Every line left belongs to this run (each leg's command
line names the run folder, whose random suffix is unique): stop each with
`kill <pid>` and run the check again. Never `pgrep -f` or kill by a
generic name: another run may be live. A stopped pass counts as failed.
The same check, before cleanup and before the report, confirms no task of
this run is still running.

## Pin what is sent

Before any leg starts, record the sha256 of every outgoing file
(`shasum -a 256 "<run folder>/<file>"`) and, in a repo,
`git -C "<repo root>" rev-parse HEAD`. After every leg returns and before
the merge, check again by **re-creating, not re-hashing**: read HEAD again,
and for a review re-create the patch exactly as it was first made (the
same diff command; for uncommitted scope the same throwaway-index command)
into a fresh file, `<run folder>/review-recheck.patch`, and compare its
sha256 with the recorded one. Re-hashing the frozen patch proves nothing
about the live working tree, which Codex `--uncommitted` reads. For a
plan, the plan skill's step 2 names the checks (snapshot sha256, HEAD,
clean tree). Any change means the legs saw different
inputs: the round or review is void, not retried; say so and start again
on the new state. Never merge findings across versions.

## Secret scan, before any leg starts

Scan every file that will leave the machine (patch, plan snapshot, brief,
pack, public ledger, joined prompt files). The scan prints only file:line
and the pattern's number (its line in `secret-patterns.txt`), never the
matched text, so no secret value reaches the tool output. List the files
after `for f in`:

```bash
cd "<run folder>" && n=0; st=CLEAN; while IFS= read -r pat; do n=$((n+1)); for f in <file> <file>; do c=$(grep -c -I -E -i -e "$pat" "$f"); rc=$?; if [ $rc -eq 0 ]; then st=HIT; grep -n -I -E -i -e "$pat" "$f" | cut -d: -f1 | while read -r ln; do echo "$f:$ln:pattern-$n"; done; elif [ $rc -ne 1 ]; then st=ERROR; echo "$f:scan-error"; fi; done; done < "<shared dir>/secret-patterns.txt"; echo "SCAN: $st"
```

PowerShell (untested; `Select-String` is case-insensitive by default, and
only the line number is printed):

```powershell
Set-Location '<run folder>'; $n = 0; $st = 'CLEAN'; foreach ($pat in Get-Content '<shared dir>\secret-patterns.txt') { $n++; foreach ($f in '<file>', '<file>') { try { Select-String -Path $f -Pattern $pat -ErrorAction Stop | ForEach-Object { "$($f):$($_.LineNumber):pattern-$n"; $st = 'HIT' } } catch { "$($f):scan-error"; $st = 'ERROR' } } }; "SCAN: $st"
```

- `SCAN: CLEAN`: proceed.
- `SCAN: HIT`: stop before any leg. Show the user the printed file:line
  and pattern numbers. Never print, quote or display the hit lines
  yourself. The user decides: redact and re-scan, drop the file, or
  confirm it is a fixture or example (proceed; the report says so).
- `SCAN: ERROR`: the scan itself failed on a file. Treat it as a hit and
  stop.

The patterns catch known shapes only (private-key blocks, cloud and
vendor keys, tokens, URLs with a password, quoted or `.env` style secret
assignments). Encoded or split secrets pass. It is an extra check, not a
guarantee: the rules in these skills are prompt text an agent follows.

## Cleanup, every run, any outcome

In this order:

1. Confirm no task of this run is still running (the stop check above).
2. Remove any co-coder worktree:
   `git -C "<repo root>" worktree remove --force "<run folder>/wt"`, then
   `git -C "<repo root>" worktree prune`.
3. Re-enable any Gemini MCP servers this run disabled (gemini.md, "MCP
   servers").
4. Delete the folder and check it is gone:

```bash
rm -rf "<run folder>" && test ! -e "<run folder>" && echo GONE
```

No `GONE`: report it. Keep the folder only if the user asked. `--ephemeral`
covers only Codex's own session files, and Gemini keeps its own copy of
each conversation; deleting the folder does not remove that.

## Pausing a plan run

There is no durable run directory by default. When a plan run must pause
(a quota reset, an owner answer, or implementation that will outlive the
session before the closing review), copy only the plan, the points ledger
and a state line to `<paused dir>/<slug>/`, where `<paused dir>` is a
private directory the user names, outside every repo. If the user names
none, keep the run folder itself instead (skip its deletion until the run
ends) and say so: it then holds everything the run wrote, and it is
deleted at cleanup when the run ends.

```bash
umask 077 && mkdir -p "<paused dir>/<slug>" && cp "<run folder>/plan.md" "<paused dir>/<slug>/" && for f in ledger.md plan-approved.md; do if [ -e "<run folder>/$f" ]; then cp "<run folder>/$f" "<paused dir>/<slug>/"; fi; done; ls "<paused dir>/<slug>/"
```

PowerShell (untested):

```powershell
New-Item -ItemType Directory -Force -Path '<paused dir>\<slug>' | Out-Null; Copy-Item '<run folder>\plan.md' '<paused dir>\<slug>\' -ErrorAction Stop; foreach ($f in 'ledger.md', 'plan-approved.md') { if (Test-Path "<run folder>\$f") { Copy-Item "<run folder>\$f" '<paused dir>\<slug>\' } }; Get-ChildItem '<paused dir>\<slug>'
```

`plan.md` always exists (it carries the change log); `ledger.md` exists
only from round 1 and `plan-approved.md` only after approval, so the loop
copies each only if present. Then write `<paused dir>/<slug>/state.md`
with one line: skill, date, plan version, next attempt number, complete
rounds used, Gemini seat, open BLOCKER and SHOULD counts, why it paused,
what resumes it. Never copy critic outputs, prompts, patches, packs or
logs. Tell the user what was kept and where: the plan and ledger can hold
anything the plan says.

To resume: create a new run folder, copy the files back, continue at the
recorded attempt number. When the run ends (closed, rejected, or dropped
by the user), delete the paused copy:

```bash
rm -rf "<paused dir>/<slug>" && test ! -e "<paused dir>/<slug>" && echo GONE
```

Retention: at the start of every plan run, if the user has named a paused
directory, run `ls -l "<paused dir>" 2>/dev/null || echo "nothing paused"`
and ask the user once about any folder older than 14 days: resume it or
delete it. Never delete one unasked.

## Run log, only if the user named one

If the user has named a run-log file (outside any repo), append one line
per run; **never create one unasked, and never ask every run**. Counts
only: date, skill, slug, legs and models that ran (Gemini seat per pass),
rounds complete and incomplete (plans), and per pass: calls, wall-clock
minutes, findings by grade, confirmed vs rejected, unique confirmed
findings (found by that pass alone), rebuttals conceded. Never plan text,
code, finding text, secrets or customer data.

```bash
umask 077 && printf '%s\n' '<one line of counts, no single quote in it>' >> "<run-log file>"
```

When a defect a run should have caught surfaces later (a later review,
production, a test), append a line then: date, slug, and `MISSED-BY-ALL`
or the leg and pass that raised it; nobody can know a miss at review time.
Cut a pass only after enough representative runs show it adds no unique
confirmed findings.

## Working rules for every run

These apply to all seven skills. They change how work is briefed and
repeated. They do not change the blind legs, the pinned snapshot, the gate
or any approval.

- **Briefs to a Claude subagent** (finders, verifiers, fixers) carry the
  goal, why it matters and a done-when test per item, plus paths and
  finding ids. No step script unless order matters. The prompt templates
  for Codex and Gemini stay as written.
- **Reuse evidence.** Test, build or fetch output already recorded for the
  same pinned commit or the same bytes is cited in the report, not re-run.
  Re-run only what changed or was never run. A leg's own claim is not
  evidence; verifying each finding against the code stays.
- **After a fix round in dual-review or tri-review, one confirming pass.**
  Pin the fixed state as a new snapshot (new hash and secret scan, as in
  "Pin what is sent"), then send it with the open finding ids to one leg
  (the one that raised most of them) and ask for each finding CLOSED or
  OPEN plus anything the fix broke. Do not start a fresh full run. Run the
  full skill again only when the fix touches auth, billing, production
  data or rollout, or rewrote more than the findings asked for.
  Text the fix rewrote is re-read once.
  Plan skills (dual-plan, tri-plan) keep their own rule: every revised
  plan goes to every lens or critic.
- **Small work stays in the main loop**: single reads, one-file edits,
  report text. Spawn only for a blind leg, a pinned model, or parallel work.
- **Every subagent return ends with an "Issues:" line**: broken tool,
  denied command, missing file, failed credential, or "none". The final
  report carries it just above any closing block the skill requires (such
  as the waiver block). Never work around a deny.
