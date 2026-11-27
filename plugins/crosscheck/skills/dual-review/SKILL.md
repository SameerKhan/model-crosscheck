---
name: dual-review
description: Dual code review: run Claude's /code-review AND OpenAI Codex CLI review on the same diff, then merge both into one consolidated report. Use when the user says "dual review", "review with both", "Claude + ChatGPT review", or before a merge when they want two independent reviewers.
---

# Dual review (Claude + Codex/ChatGPT)

Two independent reviews of the same diff, merged into one report. The value is
in the merge: agreement between two different models is a strong signal;
disagreement tells the user where to look manually.

This is /tri-review without the Gemini leg. When the two skills differ on
anything except Gemini, /tri-review's rule is the current one: bring this
file back in line rather than following the older wording.

> **Sibling skills.** `/dual-review`, `/tri-review` and the rest name the
> other skills in this set. Installed as the plugin, invoke them as
> `/crosscheck:<name>`; as plain copies, as `/<name>`. Either way their
> files sit next to this one, so "see /tri-review's Notes" means
> `../tri-review/SKILL.md` relative to this skill's base directory.

## Model per leg: pin both

| Leg | Model | Where it's set |
|---|---|---|
| **Claude** (blind findings, verification, merge) | the newest available release of a top-tier Claude family (2026-09: Fable 5.1 or Opus 5.5) | the session model, see below |
| Codex | the CLI's default under config isolation, read the `model:` line Codex prints at startup; `-c model=...` to override | `--ephemeral --ignore-user-config -s read-only`, effort forced to `high` |

The Claude leg holds the repo context, verifies Codex's findings, and writes
the merge, so it must not be the cheap seat. Check the active model (stated
in the session's environment context; `/status` confirms it) before step 1.
On the newest release available to you of a top-tier family
(Fable/Opus-class; as of 2026-09, Fable 5.1 or Opus 5.5; the names date,
the rule does not; a `[1m]` context-window suffix is the same model):
proceed. On a fast/cheap tier (Haiku/Sonnet-class), or a top-tier release
whose family has a newer one available (as of 2026-09, Fable 5 or Opus 5):
stop, say which model the Claude leg would
run on, and ask the user to switch via `/model` and re-invoke. Pin any
subagent explicitly: `subagent_type` (Agent tool) or `agentType` (Workflow
scripts) without `model` inherits that agent definition's own model.

## Cross-platform: the snippets below are bash/zsh

On Windows (PowerShell) several of them break outright. Detect the shell and
translate; don't paste the bash form and hope:

| bash/zsh | PowerShell |
|---|---|
| `mktemp` | `(New-TemporaryFile).FullName` |
| `mktemp -d` (the run folder) | `New-Item -ItemType Directory -Path (Join-Path $env:TEMP ("dual-review." + [guid]::NewGuid().ToString('N')))` |
| `cmd - < prompt.md` | `Get-Content prompt.md -Raw \| cmd -`, PowerShell **reserves `<`** and errors on it |
| `codex exec ... < /dev/null` | `$null \| codex exec ...` (closes stdin; untested on Windows) |
| `GIT_INDEX_FILE="$TMPIDX" git ...` | `$env:GIT_INDEX_FILE = $TMPIDX; git ...; Remove-Item Env:GIT_INDEX_FILE` |
| `diff -u /dev/null <file>` | `git diff --no-index -- NUL <file>` (git's own diff, no repo needed; exits 1 when there is a difference, which is expected) |
| `cat a b > c` | `Get-Content a, b -Raw \| Set-Content c` |
| `rm -rf "$RUN"` | `Remove-Item -Recurse -Force $RUN` |
| `~/.codex/config.toml` | `$env:USERPROFILE\.codex\config.toml` (or `$env:CODEX_HOME\config.toml`, `CODEX_HOME` is the directory, not the file) |

`codex` is on PATH on Windows when installed normally; the
`codex-code-mode-host` symlink trap in the Notes is macOS-only.

## Steps

0. **One private run folder.** Create `RUN=$(mktemp -d)` (mode 700; on
   Windows, `New-Item -ItemType Directory` under `$env:TEMP`) and check it
   is not inside a git work tree
   (`git -C "$RUN" rev-parse --is-inside-work-tree` must fail). Every file
   this skill writes (patch, prompts, Codex output and log, the Claude
   leg's findings) goes in it, except a run-log file the user named, which
   stays where they named it. Wherever a step below says `mktemp`, create
   the file inside the run folder instead (`mktemp "<run folder>/<name>.XXXXXX"`).
   **Shell variables do not survive between Bash
   calls**: write the literal paths into every command instead of relying
   on `$RUN`, `$PATCH` or `$OUT` from an earlier call.

1. **Determine diff scope.**
   - **Find the trunk first; never assume `main`.** If the repo's CLAUDE.md
     or AGENTS.md names one, use it (if both name different trunks, stop
     and ask). Only when neither does, ask the server:
     `git ls-remote --symref origin HEAD`, taking the branch from its
     `ref: refs/heads/<name>` line, never the cached `origin/HEAD` (old clones can still point it at a dead branch). Check the
     name with `git check-ref-format --branch "<name>"` and quote it. Then
     `git fetch origin "<trunk>" && git rev-parse --verify "origin/<trunk>"`.
     No source, or fetch/validation fails: stop and ask. Name the trunk in
     the report.
   - Branch has commits vs the trunk: scope = `origin/<trunk>...HEAD`,
     Codex flag = `--base origin/<trunk>`, the SAME ref as the patch file;
     a stale local trunk silently gives Codex a different diff.
   - Only uncommitted working-tree changes: Codex flag = `--uncommitted`
     (which includes untracked files). Write the patch with this block
     instead of step 2. It marks untracked files in a THROWAWAY index copy,
     so the real staging area is never touched:

     ```bash
     TMPIDX=$(mktemp "<run folder>/idx.XXXXXX"); PATCH="<run folder>/dual-review.patch"
     cp "$(git rev-parse --git-path index)" "$TMPIDX"
     GIT_INDEX_FILE="$TMPIDX" git add --intent-to-add --all
     GIT_INDEX_FILE="$TMPIDX" git diff HEAD > "$PATCH"
     rm -f "$TMPIDX"
     git -C "$(git rev-parse --show-toplevel)" ls-files --others --exclude-standard
     ```

     Read that untracked list before the review starts; stop and ask if it
     holds secret-looking files (`.env*`, keys). /code-review reads
     `git diff HEAD`, which omits untracked files: review those from the
     patch.
   - Both committed AND uncommitted changes: `--base` and `--uncommitted`
     are mutually exclusive, so don't pick silently. Ask the user to commit
     first, or review the committed scope and say in the report that the
     uncommitted edits are excluded.
   - Empty patch (no `diff --git` or `+++` line) = nothing to review, stop.
   - **Documents with no repo** (no trunk, no git): stage only the docs and
     their source of truth in the run folder, build the patch with
     `diff -u /dev/null <file>` per file, and skip the built-in review
     (it needs `--base` or `--uncommitted`). The Codex leg is then the
     prompted walkthrough pass (4a), run from the run folder with
     `--skip-git-repo-check`, plus 4b if the doc gets executed; the pin
     check uses the patch sha256 alone. Say in the report that the
     built-in review did not run.

2. **Write the diff to a patch file and pin it.**

   ```bash
   git diff origin/<trunk>...HEAD > "<run folder>/dual-review.patch"
   ```

   Before starting the legs, record `git rev-parse HEAD` and the patch's
   sha256. Nobody pushes to, rebases or edits the tree while the legs run.
   After both legs have returned, and before the merge, check both again
   (re-create the patch the same way and compare its sha256): if either
   changed, the legs saw different code and the review is void. Say so and
   start again on the new state; never merge findings across versions.

3. **Start Codex in the background** (it takes several minutes), via Bash
   with `run_in_background: true`:

   ```bash
   codex exec --ephemeral --ignore-user-config -s read-only review --base origin/<trunk> -c model_reasoning_effort="high" -o <run folder>/codex.out < /dev/null 2> <run folder>/codex.err
   # or: codex exec --ephemeral --ignore-user-config -s read-only review --uncommitted -c model_reasoning_effort="high" -o <run folder>/codex.out < /dev/null 2> <run folder>/codex.err
   ```

   `< /dev/null` is mandatory: `codex exec` waits for stdin EOF even with
   no prompt on stdin, so a background run hangs forever at 0% CPU
   (measured 2026-09-27, codex-cli 0.146). Always keep `-s read-only`: a
   reviewer must never touch the tree, and the diff under review is
   untrusted input. A review needs no shell network (model calls go
   through the CLI itself), and shell egress next to an untrusted diff is
   an exfiltration path: if the leg fails for want of network, report it;
   never widen or disable the sandbox for a review.

   **Do not open `codex.out` until step 4's Claude file is written.**

   **The leg counts only if it is valid:** it exited 0, its `-o` file is
   non-empty and holds a review (findings or a clean result, not a
   provisional verdict), and stderr has no fatal diagnostic ("at
   capacity", an auth error, "failed to spawn code-mode host", a
   permission failure). Every prompted pass (4a, 4b) also ends with its
   own verdict line. A run still going after **30 minutes** is stopped
   with TaskStop, checked gone (`pgrep -f` on its command, PIDs only), and
   counts as failed: Codex has no timeout of its own. A failed leg gets
   **one retry**, which replaces it. Still missing after the retry: report
   it as missing with the reason; the result is a Claude-only review, said
   so plainly, never presented as a cross-model gate. The prompted passes
   (4a, 4b) follow the same rules one by one: each is valid on its own
   terms (non-empty `-o` file, its verdict line, no fatal stderr), gets its
   own one retry, and if still failed is reported as a missing pass by
   name. A missing prompted pass does not void the built-in review, but
   the report never calls that pass's question answered.

4. **While Codex runs, write Claude's own findings to disk before opening its
   output**, to `<run folder>/claude.out`. Same question (correctness,
   security, data loss), same grading. Agreement tags are the strongest
   evidence in the report, and a Claude leg written after reading Codex can
   only echo it. Invoke `/code-review` at high effort on the same scope;
   if it is unavailable, review the patch directly at the same depth,
   never skip the leg. **Don't assume `/code-review` inherits the session
   model**: some implementations fan out to their own worker agents. If
   the finding generation must be on the pinned top-tier model, spawn the review agents
   directly with an explicit `model:`.

   **Grading, both legs:** BLOCKER = a demonstrated failure caused or
   exposed by this change (may cite unchanged lines it newly exercises);
   SHOULD = a real gap shippable at a stated risk; NIT = never matters.
   Codex built-in `review` grades P0-P3 and takes no prompt: P0/P1 →
   BLOCKER, P2 → SHOULD, P3 → NIT. Severity is the raising leg's; Claude may
   rebut a grade with evidence (step 6), never quietly lower it. Legs
   grading one finding differently: file it under the higher grade, show
   both grades.

   **OWNER-DECISION.** A finding that only the user or a named resource owner
   can settle (a policy, whether a credential may be used, a retention
   term, a product choice) is marked `OWNER-DECISION` in addition to its
   grade, saying exactly what must be decided. Every prompted pass (4a,
   4b) is told it may use this label. Only the leg that raised the finding
   can apply it. Claude still verifies it in step 5: if CONFIRMED, it goes to
   the user as a decision in the report, keeping its grade, instead of to
   the rebuttal; if REJECTED, it goes through step 6 like any other
   finding.

4a. **Playbook, prompt, plan, doc or config diffs: add a prompted Codex
   pass** alongside the built-in review, never instead of it (it is the
   one pass whose question Claude did not write, and the built-in review takes
   no prompt). Plain `codex exec` with question + patch inlined:
   `cat "<run folder>/walk-q.md" "<run folder>/dual-review.patch" > "<run folder>/walk.md"; codex exec --ephemeral --ignore-user-config -s read-only -c model_reasoning_effort="high" -o "<run folder>/walk.out" - < "<run folder>/walk.md" 2> "<run folder>/walk.err"`
   (the 4b operations pass runs the same way with its own prompt and
   files). Question: walk each changed section as an agent executing it
   literally, reading the whole touched file: where does it run a command
   that fails or hangs, meet contradicting instructions, hit an
   undecidable step (undefined input, unresolvable reference), or leak
   data? Grade each BLOCKER / SHOULD / NIT; if a point can only be settled
   by the user or a resource owner (a policy, whether a credential may be
   used, a retention term, a product choice), also mark it OWNER-DECISION
   and say what must be decided. End with the line `Verdict: CLEAN` or
   `Verdict: FINDINGS`. Read inside the repo only, never credential stores
   (`~/.claude.json`, `~/.codex/`, `~/.gemini/`, `~/.aws/`, `~/.ssh/`,
   `.env*`). Findings on lines the change neither touches nor newly
   exercises are **PRE-EXISTING**: listed separately, never
   merge-blocking. A whole-repo walkthrough is a separate periodic audit,
   not this gate.

4b. **When the diff is something that gets EXECUTED (a runbook, plan,
   migration, CI config, IaC, or deploy script), add an operations pass.**
   Same patch, separate prompt:

   > Assume this will run unattended, in production, with the credentials
   > the operator already holds. What privileges does it need, and are they
   > enforced or merely assumed? What shared or long-lived state does it
   > mutate? What untrusted input does it fetch or parse, and what can that
   > egress path reach? What secrets or raw data does it write, where, with
   > what permissions and retention, and can any of it reach version
   > control? What happens on failure (orphaned processes, tunnels, temp
   > state), and is cleanup failure detected or merely hoped for? What does
   > a partial run leave behind? Read files inside the repository only;
   > never open credential stores (`~/.claude.json`, `~/.codex/`,
   > `~/.gemini/`, `~/.aws/`, `~/.ssh/`, `.env*`). If an answer depends on
   > one, say which fact you needed. Grade each point BLOCKER (a failure
   > this change causes or exposes, named concretely), SHOULD, or NIT; a
   > concern about the whole toolchain rather than this change is at most
   > SHOULD. If a point can only be settled by the user or a resource
   > owner, also mark it OWNER-DECISION and say what must be decided.
   > Verdict: AUTHORIZE if no BLOCKER remains, else DO-NOT-AUTHORIZE.

   Reviewing such a diff for "bugs" alone reliably misses this whole
   class, because nobody was asked.

4c. **Execute state-machine logic; don't just read it.** For supervisors,
   retry/backoff, cleanup handlers, signal handling and exit-code
   contracts, write the truth table and actually run it on the Claude leg.
   Codex stays read-only; the Claude leg is where deliberate, scoped
   execution belongs. Running the diff's code is running untrusted code:
   only do it when the user owns the change, and only in a disposable
   directory with no credentials in the environment and no network.
   Extract the state machine into a test harness rather than running the
   whole script; if that is not possible, ask first.

5. **Merge the findings** once every pass is done. Dedupe by file + line +
   issue, then rank:

   ⚠️ **Agreement is only strong when the reviewers were asked different
   questions.** Two models that shared one prompt share its blind spots.
   Silence from both on a category usually means nobody asked about it.

   - **Both agree**: report first.
   - **One leg**: report after, tagged with that leg.
   - **Verify every finding before reporting it, agreement included**:
     agreement sets priority, not an exemption. Check against what was
     reviewed (HEAD for a branch review, the patch or working tree for an
     uncommitted one), never the base commit, where new lines do not
     exist; use the base only to decide pre-existing. Mark CONFIRMED or
     REJECTED with the reason. Never relay a Codex finding unverified.
   - **Standing risks.** Only if the user has named a list of known systemic risks (see
     /tri-review step 5, `../tri-review/SKILL.md`, for which lists count;
     a starter ships there as `standing-risks.example.md`, never in force
     by itself). Before appending it, remove every entry that concerns only
     another vendor's CLI (this run sends work to OpenAI alone, and those
     entries can describe that vendor's configuration). Append the rest to
     every prompted pass (4a, 4b) with "cite a matching point as SR-n,
     with made worse yes / no"; the
     leg makes the match. A match Claude proposes
     for a leg's finding (including the built-in review's) goes through
     the step 6 grade rebuttal. A matching finding is reported by
     reference with "made worse by this change: yes / no" plus one
     sentence of evidence for a "no"; yes makes it a BLOCKER again. No
     list: report every finding normally. A new
     systemic claim goes to the user as a finding; Claude never adds to the list
     or match loosely to clear the gate.

6. **Rebuttal round, a refuted finding gets one defense.** For Codex
   findings REJECTED in step 5, send Codex ONE follow-up with each finding
   plus Claude's refutation evidence, asking it to CONCEDE or DEFEND with code
   citations (a Claude-only finding that verification rejects is dropped
   with the reason noted). Grade disputes ride the same round: a finding Claude
   confirms but would grade lower goes back as CONCEDE-GRADE /
   DEFEND-GRADE, the finding is kept either way, and an unresolved grade
   is `[disputed]` with both grades, filed under the higher.
   Write the follow-up to `<run folder>/rebut.md` first (never inline in
   double quotes: backticks or `$(...)` in a quoted finding would run in the
   shell), then
   `codex exec --ephemeral --ignore-user-config -s read-only -c model_reasoning_effort="high" -o "<run folder>/rebut.out" - < "<run folder>/rebut.md" 2> "<run folder>/rebut.err"`.
   Require the reply to open by quoting the disputed finding's file:line
   verbatim; a bare CONCEDE with no quote is a failed run, not a
   concession: re-send once.
   Concede → drop silently. Defend → re-examine once; if Claude still disagrees,
   report it as **[disputed]** with both positions and Claude's recommendation;
   the user rules. One rebuttal round only. Skip when nothing was rejected.
   The follow-up carries only the finding, the evidence and the CONCEDE /
   DEFEND (or CONCEDE-GRADE / DEFEND-GRADE) request. For a grade dispute it
   may state the grade Claude proposes, as part of the evidence, and asks Codex
   to reply with its final grade. It never instructs Codex what to conclude or how to label the point
   ("concede this", "mark it OWNER-DECISION").

7. **Report one consolidated list**, grouped BLOCKER, SHOULD, NIT, then
   PRE-EXISTING and matched standing risks, tagged by source: `[both]`,
   `[claude]`, `[codex]`, or `[disputed]`, naming the pass when it was not
   the baseline review (operations, walkthrough). Never omit a disputed
   finding. Open BLOCKERs = the review recommends against merging; the user
   decides. The report also lists every OWNER-DECISION with what must be
   decided, whether the Codex leg was missing or retried (and why), and
   whether the pin check passed: run it once more just before reporting,
   since steps 5 and 6 take time. At the end, for any outcome, confirm no
   Codex run is still going, then `rm -rf` the run folder by its literal
   path and check it is gone; report it if not. If the user has named a
   run-log file (outside any repo; never create one, never ask every run),
   append counts only: date, slug (branch or short change name), findings per leg and pass by grade,
   confirmed vs rejected, rebuttals conceded. Defects surfacing later are
   appended then, as `MISSED-BY-ALL` or credited to the leg that raised
   them. Never log code, secrets or customer data.

## Notes

- **Hung or thinking?** Check elapsed time and CPU of the exact process:
  `ps -Ao pid,etime,%cpu,command | grep '[c]odex exec'`. Sustained 0.0% CPU
  with nothing new in `$ERR` means hung. Counting `codex` processes proves
  nothing (IDE app-servers and MCP children match too), and piping the run
  through `| tail` buffers the output so a working run looks identical to a
  hung one. macOS has no `timeout` command by default.
- Requires the OpenAI Codex CLI (`codex`) installed and authenticated
  (`codex login`). Don't change the user's global `~/.codex/config.toml`;
  use `-c` overrides only.
- Under config isolation your `~/.codex/config.toml` model pin does **not**
  apply, the CLI's built-in default runs unless you pass `-c model=...`.
  Codex prints `model: <name>` in its startup header on every run: read it
  off the first lines of the leg's output, and if it is a mini/small tier,
  re-run with `-c model=<your flagship>` (and pass that explicitly from then
  on, the default tracks the CLI release, not your choice). Effort `high`
  on a small model still yields a shallow reviewer, and the merge logic
  would then treat "Codex found nothing" as an independent signal.
- **`-s read-only` sandboxes the shell, not MCP**: which is why the step 2
  command also passes `--ephemeral --ignore-user-config`. Without them, a
  `~/.codex/config.toml` that wires MCP servers (databases, billing, mail)
  boots that fleet while Codex parses an untrusted diff. Auth still works
  (`--ignore-user-config` skips only `config.toml`), and `--ephemeral` also
  keeps the diff out of persisted session files. With the config skipped its
  pins no longer apply, so keep effort explicit and add `-c model=...` if
  the CLI's default model isn't the one you want reviewing.
- macOS + Codex desktop app: if `codex` is a symlink into the app bundle,
  the sibling helper `codex-code-mode-host` must be symlinked into the same
  directory too, codex resolves that helper next to the invoked binary, and
  without it every run fails with "failed to spawn code-mode host" and
  returns a useless provisional verdict. If you hit that error, recreate both
  symlinks and re-run. Check where `codex` actually points with `ls -l`
  rather than assuming: as of 2026-07 it resolves to
  `/Applications/ChatGPT.app/Contents/Resources/codex`, not `Codex.app`.
- Codex reads `AGENTS.md` for project context automatically. If the repo
  only has a CLAUDE.md, consider keeping an `AGENTS.md` copy so both models
  see the same ground rules.
- If Codex reports an auth error, tell the user to re-login (app or
  `codex login`), do not attempt to fix auth yourself.
- **Prompt-mode Codex in a non-git directory needs
  `--skip-git-repo-check`** or it exits 1 with "Not inside a trusted
  directory" and empty stdout. For documents, stage only the doc and its
  source of truth in the run folder and build the patch with
  `diff -u /dev/null <file>`.
- **"Selected model is at capacity" exits 0**: no `-o` file, the error only
  in stderr. A missing or empty `-o` file = failed leg whatever the exit
  code; retry once.
- **Give it 15 minutes before calling it hung.** Stderr goes quiet once the
  files are read; that silence is the model thinking.
