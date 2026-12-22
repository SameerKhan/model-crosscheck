# Running a crosscheck: scripts, folder, launching, pinning, cleanup

## Scripts

The mechanical safety steps are scripts in `<shared dir>/bin/`, so a flag or
a check cannot be forgotten. Call them with `bash "<shared dir>/bin/<name>"`.
Each prints a short status and explains itself in its header. A bare script
name in running text, such as `freeze.sh --check`, stands for that full form.

| Script | Does |
|---|---|
| `preflight.sh` | free check of CLIs, login, models, retirement dates, Gemini quota |
| `make-patch.sh` | builds the patch under review, the same bytes every time |
| `freeze.sh` | freezes a plan, brief or pack, and later proves nothing moved |
| `join.sh` | joins prompt parts, refuses an unfilled template, scans the result |
| `leg.sh` | launches one outside pass: flags, scan, time limit, validity |
| `scan.sh` | the secret scan (the two above call it) |
| `legs.sh` | lists this run's processes that are still alive |

They need bash, git and python3: macOS, Linux, or Windows through WSL.

**The scripts must be outside the work they check.** If `<shared dir>` is
inside `<repo root>`, stop: a branch could rewrite its own checks. Ask the
user to install the plugin, or to copy it to their home directory.

## Placeholders

`<shared dir>`, `<run folder>`, `<repo root>`, `<review root>`, `<base>`,
`<trunk>`, `<name>` (a pass's name), `<K>` (attempt), `<V>` (plan version),
`<codex-model>`, `<codex-effort>`, `<gemini-seat>` (options.md). Write each
one out in full in every command: shell variables and the working directory
do not carry over between calls.

**Untrusted names.** Branch names, file names and paths a model cites can
hold `$(...)` or backticks, and double quotes do not stop the shell running
them. Put such a name in a command only if every character is in
`A-Z a-z 0-9 . _ / @ + -`. Otherwise read the file with the file-reading
tool, or stop and ask.

## The run folder

One per run, made before any file is written, in the session's scratchpad
directory if it has one (put it in place of `${TMPDIR:-/tmp}`), else the
system temp directory:

```bash
umask 077 && P="${TMPDIR:-/tmp}" && ! git -C "$P" rev-parse --is-inside-work-tree 2>/dev/null && D=$(mktemp -d "$P/<skill>.XXXXXX") && D=$(cd "$D" && pwd -P) && mkdir "$D/out" "$D/private" "$D/docs" && echo "RUN FOLDER: $D"
```

No `RUN FOLDER:` line: it is inside a repo or could not be made; stop.

- Everything the run writes lives here, never in a repo. Begin every command
  that writes a file with `umask 077 &&`.
- `out/` holds the outside replies: `<name>.out`, with diagnostics in
  `<name>.log`. **Do not open anything in `out/` until the skill's blind
  Claude step is on disk.** `private/` holds Claude's own blind work.
- Pass names are never reused; a retry adds `-r2`.
- **Documents with no repo:** copy only the documents and their source of
  truth into `docs/`, use `<run folder>/docs` as `<repo root>`, and skip
  every git step.

## Preflight, once per run

```bash
bash "<shared dir>/bin/preflight.sh" codex=<codex-model>:<codex-effort> gemini=<gemini-seat>
```

Leave out `gemini=` for the dual skills and for `gemini=off`. It sends no
prompt. Any `STOP`: tell the user what it says (options.md, "When a model is
gone"). A login problem is theirs to fix (`codex login`, or `agy` once in a
terminal).

A vendor that stays unavailable: offer the smaller honest run. Gemini
missing: the dual sibling, or a two-model run under that name. Codex
missing: wait or stop for plans; "two-model: Claude + Gemini" for the rest.
Never run short-handed under the full name.

## Launching a pass

1. Fill the templates (egress.md) and join them into
   `<run folder>/<name>.prompt.md`. A plain name is a file in the run
   folder; `@` marks material under review, which may itself contain the
   text `<FILL:`:

   ```bash
   bash "<shared dir>/bin/join.sh" "<run folder>" <name> "<instruction part>" "@<material part>"
   ```

2. Launch it in the background (Claude Code: `run_in_background: true`), one
   call per pass, all passes of a step together:

   ```bash
   bash "<shared dir>/bin/leg.sh" codex --run "<run folder>" --name <name> --dir "<where it reads>" --model <codex-model> --effort <codex-effort> --receipt-file "<file>" --receipt-prefix "PLAN: " --verdict "<A|B>"
   ```

   ```bash
   bash "<shared dir>/bin/leg.sh" gemini --run "<run folder>" --name <name> --dir "<where it reads>" --model <gemini-seat> --limit <minutes> --read "<file outside that directory>" --receipt-file "<file>" --receipt-prefix "READ: " --verdict "<A|B>"
   ```

   - `--receipt-file` and `--receipt-prefix`: the reply must open with the
     prefix plus that file's first line. Leave both out when the prompt asks
     for no receipt, and the prefix out when the file holds the whole line.
   - `--verdict`: the verdicts that prompt allows, split by `|`
     (`\|` in the tables is only Markdown).
   - `--read` is Gemini only; repeat it for each file.
   - Limits are 30 minutes for Codex (45 at `xhigh` or `max`) and
     `--limit` for Gemini: 8 for a review or rebuttal, 25 for a plan
     critique, 12 for the rest; double the 8 and the 12 on Carbon.

It prints one line. `OK`: the reply counts. `FAILED`: it was sent but does
not count, with the reason. `REFUSED`: nothing was sent; fix the cause.

**A failed pass gets one retry**, which replaces it: copy the prompt to
`<name>-r2.prompt.md` and launch it as `<name>-r2`. The built-in review has no
prompt: launch it again under the new name.
Still failed: name the pass as missing in the report, with the reason, and
never call its question answered. A quota or login failure is not retried:
treat it like a preflight `STOP`. The script checks form. Claude still reads
the reply for substance: an answer that skipped its question has failed.

## Secret scan

`join.sh` and `leg.sh` scan every prompt, and `leg.sh` scans everything given
with `--read`. Scan the patch or the frozen file yourself as well, before any
leg starts, because the built-in review reads the repo with no prompt:

```bash
bash "<shared dir>/bin/scan.sh" "<file>" "<file>"
```

- `CLEAN`: go on.
- `HIT`: stop before any leg. Show the user the printed file, line and
  pattern number, never the text. If they say it is a fixture, go on, and say so in the report.
  `leg.sh` lists the hits again and prints a code for those exact files: add
  `--scan-ok <code>` only when the user has seen every hit it lists. If it is real, it is
  removed **from the source** and the run starts again: the built-in Codex
  review reads the repo itself, so a redacted patch would hide nothing.
- `ERROR`: nothing was proved. Fix it; never go on.

It knows common shapes only. Encoded or split secrets pass.

## Pinning

Every leg must judge the same thing. The skill freezes its input
(`make-patch.sh` or `freeze.sh`), and after the last leg returns, before
merging, proves nothing moved: rebuild the patch into a new file and compare
`SHA256`, `HEAD` and `BASE`, or run `freeze.sh --check`. Any difference
voids the round: say so and start again on the new state.

## Cleanup, every run, any outcome

1. `bash "<shared dir>/bin/legs.sh" "<run folder>"` must print `LEGS: NONE`.
   Otherwise `kill` the pids it lists and check again. `LEGS: ERROR` proves
   nothing: find out why. To stop one pass early, add its name and kill only
   those. Never kill by a program name: another run may be live.
2. Remove any worktree the run made:
   `git -C "<repo root>" worktree remove --force "<run folder>/<tree or wt>"`.
   For a co-coder's `wt`, only after its changes are applied or the user
   drops them.
   Then `git -C "<repo root>" worktree list` must not show the run folder.
   If it does (a co-coder can break its own `.git` file), `rm -rf` that one
   directory, run `git -C "<repo root>" worktree prune -n -v`, and if it names
   nothing but this run's folders, the same without `-n`. Look again. Still
   listed: say so and stop here.
3. `rm -rf "<run folder>" && test ! -e "<run folder>" && echo GONE`. No
   `GONE`: report it.

To keep part of a run for later, or write the user's run log, read
`pausing.md`.

## Working rules

- **Briefs to a Claude subagent** give the goal, why it matters, a done-when
  test per item, paths and finding IDs.
- **Reuse evidence** already recorded for the same commit or bytes. A leg's
  own claim is not evidence.
- **Small work stays in the main loop.** Spawn only for a blind leg, a
  pinned model or parallel work.
- **After a fix round in a review skill, one confirming pass**, not a fresh
  full run. Pin the fixed state as before,
  write each open finding in full to `findings.md` (its ID, file:line, grade,
  and what was changed to fix it), and join `<prompts>/review-confirm.md`
  `@findings.md` `sr-codex.md` `@review.patch` as `confirm` for Codex
  (`--verdict "CLOSED|OPEN"`): never Claude, who wrote the fix. With no
  Codex, Gemini does it: join `ops-gemini.head.md` (reviewing.md, step 2; fill
  it now if the operations pass did not run)
  `<prompts>/review-confirm.md` `@findings.md` `sr-gemini.md`, with `--read`
  and the receipt file for the patch. Run the full skill again
  when the fix touches auth, billing, permissions, secrets, production data
  or rollout, or changed more than the findings asked for.
- **Every report and subagent reply ends with an "Issues:" line**: broken
  tool, denied command, missing file, failed login, or "none". Only a waiver
  block comes after it. Never work
  around a denial.
