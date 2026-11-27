---
name: tri-review
description: Triple code review: run Claude's /code-review, OpenAI Codex CLI, AND Google Gemini (Antigravity CLI) on the same diff, then merge all three into one consolidated report. Use when the user says "tri review", "triple review", "review with all three", "Claude + Codex + Gemini review", or before a merge when they want maximum independent coverage.
---

# Tri review (Claude + Codex + Gemini)

Three independent reviews of the same diff, merged into one report. The value
is in the merge: agreement across different models is the strongest signal a
finding is real; disagreement tells the user exactly where to look manually.

> **Sibling skills.** `/dual-review`, `/tri-review` and the rest name the
> other skills in this set. Installed as the plugin, invoke them as
> `/crosscheck:<name>`; as plain copies, as `/<name>`. Either way their
> files sit next to this one, so "see /tri-review's Notes" means
> `../tri-review/SKILL.md` relative to this skill's base directory.

## Model per leg: pin all three

| Leg | Model | Where it's set |
|---|---|---|
| **Claude** (verification + merge; see step 4 re `/code-review`) | the newest available release of a top-tier Claude family (2026-09: Fable 5.1 or Opus 5.5) | the session model, see below |
| Codex | the CLI's default under config isolation, read the `model:` line Codex prints at startup; `-c model=...` to override | `--ephemeral --ignore-user-config -s read-only`, effort forced to `high` |
| Gemini | the newest Gemini on the plan (2026-10: `gemini-4-argon-high`, a floor, not a pin); on a quota error, the previous generation (see Gemini preflight) | `--model` on every `agy` call |

The other two legs get their model set on the command line, Gemini by
`--model`, Codex by the CLI default under config isolation or an explicit
`-c model=`, so the Claude leg shouldn't be the one seat left to chance. It is also the load-bearing one: it
holds the repo context, verifies the other two models' findings before
relaying them, and writes the merge. Run it on the newest, most capable
Claude the plan offers at run time, **not** a fast/cheap tier, even if
that is the session default, and not a name pinned in this file: the dated
example in the table is a **floor, not an exact match**, because a tier
hard-coded last quarter quietly becomes the second-best seat when the next
model ships.

Claude cannot switch its own main-loop model, so **check before starting**.
The active model is stated in the session's environment context (the user can
also confirm with `/status`).

- On the newest release available to you of a top-tier family
  (Fable/Opus-class; as of 2026-09, Fable 5.1 or Opus 5.5; the names date,
  the rule does not) → proceed. A `[1m]` context-window suffix on the model
  id is the same model.
- On a fast/cheap tier (Haiku/Sonnet-class), or a top-tier release whose
  family has a newer one available (as of 2026-09, Fable 5 or Opus 5) →
  **stop before step 1**, say which model the Claude leg would
  run on, and ask the user to switch (`/model` lists what the plan offers,
  pick the newest top-tier Claude) and re-invoke. Don't quietly run a
  "triple review" with a downgraded Claude seat. If you genuinely can't
  classify the session model, name it and ask rather than deciding
  silently.
- Pin any subagent this skill spawns to the same tier explicitly: passing
  `subagent_type` (Agent tool) or `agentType` (Workflow scripts) without
  `model` inherits that agent definition's own model.

## Gemini preflight: pick the seat before any pass runs

Gemini plan quotas run out, sometimes for days. Probe once, **after step 2
has written a non-empty patch and before step 3 starts any leg** (no quota
is spent on a review that stops early), from inside the run folder:

```bash
cd "<run folder>" && agy --sandbox --model <newest-gemini-on-plan> --print-timeout 90s -p "Reply with exactly: OK" 2>&1 | tail -3
```

PowerShell: `if (Set-Location -LiteralPath "<run folder>" -PassThru -ErrorAction SilentlyContinue) { agy --sandbox --model <newest-gemini-on-plan> --print-timeout 90s -p "Reply with exactly: OK" 2>&1 | Select-Object -Last 3 }` (the probe runs only if the directory change worked)

- `OK` → that model is the Gemini seat (`<gemini-seat>` in every command
  below) for the run.
- `RESOURCE_EXHAUSTED` / "Individual quota reached ... Resets in <time>" →
  **fall back without asking**: probe the newest model of the *previous*
  Gemini generation at high effort (copy it from `agy models`; as of
  2026-11, `gemini-3.8-flash-high` behind `gemini-4-argon-high`) and use it
  for the **whole run**. Lower effort tiers of the same generation are not
  a fallback: they share its quota (verified 2026-11-08, the three Argon
  tiers reported one reset clock). Starting on the fallback up front costs
  nothing; finding the 429 mid-run burns a pass and its one retry.
- The fallback is usually below the dated floor: label the report
  `gemini seat: <model>, quota fallback, <default> resets in <time>`.
- The fallback gets the same patch and prompt as the default would: never
  narrow one leg's input. It is slower on broad reads (an older Flash-class
  model once timed out with no output on a whole-document review), so the
  prompt's "do NOT explore beyond the diff" limit matters more; a timeout is
  a failed leg like any other.
- If the user has said not to fall back, or the fallback is exhausted too,
  stop and ask, with the reset time(s): wait, or run the dual-model sibling
  under its own name.
- Anything else (auth error, timeout, no output) is not a quota signal:
  handle it as the Gemini-leg notes say (an auth error goes to the user),
  and do not fall back on it.

Use the chosen model, by its literal name, in every `agy` call of the run
(shell variables do not survive between agent Bash calls).

## Cross-platform: the snippets below are bash/zsh

On Windows (PowerShell) several of them break outright. Detect the shell and
translate; don't paste the bash form and hope:

| bash/zsh | PowerShell |
|---|---|
| `PATCH=$(mktemp)` | `$PATCH = (New-TemporaryFile).FullName` |
| `cmd - < prompt.md` | `Get-Content prompt.md \| cmd -`, PowerShell **reserves `<`** and errors on it |
| `codex exec ... < /dev/null` | `$null \| codex exec ...` (closes stdin; untested on Windows) |
| `GIT_INDEX_FILE="$TMPIDX" git ...` | `$env:GIT_INDEX_FILE = $TMPIDX; git ...; Remove-Item Env:GIT_INDEX_FILE` |
| `rm -f "$PATCH"` | `Remove-Item $PATCH -Force` |
| `~/.codex/config.toml` | `$env:USERPROFILE\.codex\config.toml` (or `$env:CODEX_HOME\config.toml`, `CODEX_HOME` is the directory, not the file) |
| `~/.gemini/antigravity-cli/settings.json` | `$env:USERPROFILE\.gemini\antigravity-cli\settings.json` |

`codex` and `agy` are on PATH on Windows when installed normally, the
`~/.local/bin/agy` fallback and the `codex-code-mode-host` symlink trap are
macOS/Linux-only. Everything else (the `git` commands, all CLI flags, and the
merge logic) is identical on every platform.

## Steps

0. **One private run folder.** Before step 1, create
   `RUN=$(mktemp -d)` (mode 700; on Windows, `New-Item -ItemType Directory`
   under `$env:TEMP`) and check it is not inside a git work tree
   (`git -C "$RUN" rev-parse --is-inside-work-tree` must fail). Every file
   this skill writes (patch, prompts, leg outputs and logs, the Claude
   leg's findings) goes in it, except a run-log file the user named, which
   stays where they named it: wherever a step below says `mktemp` or
   names a scratch path, create the file inside the run folder instead
   (`mktemp "$RUN/<name>.XXXXXX"`). **Shell variables do not survive between
   Bash calls** in most agent harnesses: write the literal paths into every
   command instead of relying on `$PATCH`, `$OUT` or `$RUN` from an earlier
   call. Gemini keeps its own copy of each conversation; deleting the
   folder does not remove that.

1. **Determine diff scope.**
   - **Find the trunk first.** If the repo's CLAUDE.md or AGENTS.md names
     one, use it (if both name different trunks, stop and ask). Only when
     neither names one, ask the server, not the local cache:
     `git ls-remote --symref origin HEAD` and take the branch from its
     `ref: refs/heads/<name>` line (the cached `origin/HEAD` can be years
     stale on an old clone). Treat the name as data: check it with
     `git check-ref-format --branch "<name>"` and quote it in every
     command. Then fetch it and validate:
     `git fetch origin "<trunk>" && git rev-parse --verify "origin/<trunk>"`.
     If no source names a trunk or the fetch or validation fails, stop and
     ask. Name the trunk you used in the report.
   - Branch has commits vs the trunk: scope = `origin/<trunk>...HEAD`,
     Codex flag = `--base origin/<trunk>`. Give all three reviewers the
     SAME freshly fetched ref; a stale local trunk vs `origin/<trunk>`
     silently produces different diffs.
   - Only uncommitted working-tree changes: Codex flag = `--uncommitted`,
     and review the working-tree diff on the Claude and Gemini sides.
     Newly created untracked files are missing from `git diff HEAD`, so two
     of the three reviewers would silently never see them. This block
     replaces step 2's patch write for this scope. It marks them
     intent-to-add in a **throwaway copy of the index**, so the user's real
     staging area is never touched, not even if the run is interrupted:

     ```bash
     TMPIDX=$(mktemp); PATCH=$(mktemp)
     cp "$(git rev-parse --git-path index)" "$TMPIDX"
     GIT_INDEX_FILE="$TMPIDX" git add --intent-to-add --all   # no pathspec: whole repo, from any subdirectory
     GIT_INDEX_FILE="$TMPIDX" git diff HEAD > "$PATCH"
     rm -f "$TMPIDX"
     git -C "$(git rev-parse --show-toplevel)" ls-files --others --exclude-standard   # the untracked files now in the patch
     ```

     (Verified on git 2.54: the patch carries tracked, staged and untracked
     changes; the real index is byte-for-byte unchanged. A `-- .` pathspec
     would miss untracked files outside the current subdirectory.)
     (Also: do not use
     `git add -N` on the real index and `git reset` afterwards: a bare
     reset unstages the user's work, and so does
     `git reset --pathspec-from-file` with an empty list.)

     **Read that untracked list before anything is sent.** If it holds
     anything that looks like a secret (`.env*`, keys, credentials, dumps)
     that `.gitignore` misses, stop and ask the user: the patch goes to two
     outside vendors. Claude's `/code-review` in step 4 reads `git diff
     HEAD`, which omits untracked files; review those from the patch.
   - Both committed AND uncommitted changes: `--base` and `--uncommitted`
     are mutually exclusive, so don't pick silently, ask the user to
     commit/stash first, or review the committed scope and state explicitly
     that uncommitted edits are excluded.

2. **Write the diff to a patch file** (Gemini needs it, see Notes):

   ```bash
   PATCH=$(mktemp)
   git diff origin/<trunk>...HEAD > "$PATCH"
   # uncommitted scope: already written by step 1's block
   grep -q '^diff --git' "$PATCH" || echo "EMPTY"
   ```

   **An empty patch means stop:** say there is nothing to review. Do not
   launch the legs; Gemini's receipt needs a `diff --git` header that does
   not exist, so it can only fail or fake one.

   Use a unique temp file (`mktemp`), not a fixed path, a fixed name
   collides with a concurrent review and is world-predictable. When the
   review is done, success or failure, delete every temp file this skill
   made: `rm -f "$PATCH" "$OUT" "$ERR"`. They hold the diff and the
   reviews, and `--ephemeral` only covers Codex's own session files. Inside the run folder, `mktemp "$RUN/<name>.XXXXXX"` is fine, the template is
   given explicitly; elsewhere, plain `mktemp` with no template is the portable form: BSD/macOS `mktemp -t foo.XXXXXX` treats the argument as a *prefix*
   and appends its own suffix, so the literal `XXXXXX` survives in the
   filename. The extension doesn't matter, Gemini reads the file by path.

   **Pin what is reviewed.** Before starting the legs, record
   `git rev-parse HEAD` and the patch's sha256. For a branch review,
   nobody pushes to or rebases the branch while the legs run; for an
   uncommitted review, nobody edits the working tree. After every leg has
   returned, and before the merge, check both again (re-create the patch
   the same way and compare its sha256): if either changed, the legs saw
   different code, so the review is void. Say so and start again on the
   new state; do not merge findings across versions.


3. **Run the Gemini preflight** (above) if it has not run yet, then
   **start Codex and Gemini in the background, in parallel** (each takes
   several minutes). Two separate Bash calls with `run_in_background: true`:

   ```bash
   OUT=$(mktemp); ERR=$(mktemp)
   codex exec --ephemeral --ignore-user-config -s read-only review --base origin/<trunk> -c model_reasoning_effort="high" -o "$OUT" < /dev/null 2> "$ERR"
   # or: ... review --uncommitted ... (same flags, same redirects)
   ```

   **`< /dev/null` is mandatory**: `codex exec` waits for stdin to reach
   EOF before it starts, so a background shell with an open stdin hangs
   forever at 0% CPU (see Notes: Codex leg).

   Write this prompt to `<run folder>/gemini-prompt.md` (with any
   standing-risks list from step 5 appended), then run the command below it:

   > You are a senior code reviewer. Read the file <PATCH_PATH> with read_file, it is a git diff. Review it for real bugs only (correctness, security, data loss), not style. You MAY read_file the repo files named in the diff headers for surrounding context, but do NOT search or explore beyond them and do NOT run commands. Begin your reply with one line: INSPECTED: <number of files in the diff> | <the first diff --git header line, verbatim>. If you could not read the file, output FILE-NOT-READ instead of a review. Then output findings as one line each: file:line | BLOCKER or SHOULD or NIT | issue | why it breaks. If none, output CLEAN on the line after the INSPECTED preamble. If a point can only be settled by the user or a resource owner (a policy, whether a credential may be used, a retention term, a product choice), also mark it OWNER-DECISION and say what must be decided.

   ```bash
   agy --sandbox --model <gemini-seat> --print-timeout 8m -p "$(cat "<run folder>/gemini-prompt.md")" > <run folder>/gemini.out 2>&1
   ```

   **Every prompt goes to a file first.** Never paste prompt text inside
   double quotes on a command line: backticks and `$(...)` in a quoted
   finding, a code citation or a standing-risks list would be run by the
   shell, and their output sent to the vendor. The fixed one-line
   preflight probe is the only exception. Codex reads the file on
   stdin (`- < <file>`); Gemini gets `-p "$(cat <file>)"`, whose output the
   shell does not expand again (PowerShell: `-p (Get-Content <file> -Raw)`).

   Always pass `-s read-only` (Codex) and `--sandbox` (Gemini), a reviewer
   must never touch the tree, and the diff under review is untrusted input:
   a prompt-injected diff could otherwise steer an unsandboxed agent into
   running commands. Prompt-level "do NOT run commands" text is a
   constraint, not a boundary. A review needs no network from the shell
   (the model calls go through the CLI itself, outside the sandbox), and
   shell egress next to an untrusted diff is an exfiltration path. If a leg
   fails for want of network, report it; never widen or disable the
   sandbox for a review.

   **Capture both legs' output to files** (`CODEX_OUT=$(mktemp)` via `-o`,
   `GEM_OUT=$(mktemp)` via `> "$GEM_OUT" 2>&1`) and do not open them until
   step 4's Claude file is written: output printed straight to the
   background task can surface before the Claude leg is done.

   **A leg counts only if it is valid.** Codex: it exited 0, its `-o` file
   is non-empty and holds a review (findings or a clean result, not a
   provisional verdict), and stderr has no fatal diagnostic ("at
   capacity", an auth error, "failed to spawn code-mode host", a
   permission failure). Gemini: its INSPECTED
   line matches the patch (or its findings cite files and lines that are in
   the patch, see Notes), or it said FILE-NOT-READ, which is a failure.
   Every prompted pass (4a, 4b) ends with its own verdict line. A leg still
   running after **30 minutes** is stopped with TaskStop on its background
   task, then checked gone (`pgrep -f` on its command, PIDs only), and
   counts as failed: Codex has no timeout of its own. A failed leg gets
   **one retry**, which replaces it and is not an extra leg. If Gemini's
   failure is a quota error (`RESOURCE_EXHAUSTED`, "Resets in <time>"),
   the retry runs without asking on the fallback the preflight describes
   (the newest previous-generation Gemini at high effort, probed first), and
   that model stays the Gemini seat for the rest of the run. Only if the
   user has said not to fall back, or the fallback is exhausted too, stop
   and ask, with the reset time. A leg still missing after its retry
   is reported as missing, with the reason, and the report is labelled
   **/dual-review** (Claude plus the leg that ran), never as a triple
   review. If both external legs are missing, it is a Claude-only review:
   say so, and do not present it as a cross-model gate.


4. **While they run, write the Claude leg's findings to disk before
   opening either external output.** Same baseline question as the other
   two legs (correctness, security, data loss), same grading, written to
   `CLAUDE_OUT=$(mktemp)` (never the repo). The
   agreement tags in step 7 count as the strongest evidence in the report;
   a Claude leg written after reading the others can only echo them, so
   blindness is on Claude to preserve, as in /tri-decide. Invoke
   `/code-review` at high effort on the same scope for this.
   **Don't assume `/code-review` inherits the session model**, some
   implementations fan out to their own worker agents on a tier the plugin
   chooses, not your session (the official `code-review` plugin command, for
   one, spawns its own finder agents). The model gate reliably covers the main-loop work:
   the verification pass in step 5, the rebuttal round, and the merge. If the
   finding-generation itself must run on the top tier, spawn the review
   agents directly with an explicit `model` rather than relying on
   inheritance. If `/code-review` is not available in this Claude Code,
   say so and review the patch directly at the same depth (correctness,
   security, data loss); do not skip the Claude leg.

   **Grading, all legs:** BLOCKER is a demonstrated failure caused or
   exposed by this change (it may cite unchanged lines the change newly
   exercises); SHOULD is a real gap the change could ship with, at a
   stated risk; NIT never matters to the merge. Codex's built-in `review`
   grades P0 to P3 and takes no prompt: map P0 and P1 to BLOCKER, P2 to
   SHOULD, P3 to NIT. Severity belongs to the leg that raised it: Claude
   adjudicates, so Claude may rebut a grade with evidence (step 6), never
   quietly lower it. When legs grade the same finding differently, it is
   filed under the highest grade, with every leg's grade shown.

   **OWNER-DECISION.** A finding that only the user or a named resource owner
   can settle (a policy, whether a credential may be used, a retention
   term, a product choice) is marked `OWNER-DECISION` in addition to its
   grade, saying exactly what must be decided. Every prompted pass (Gemini,
   4a, 4b) is told it may use this label. Only the leg that raised the
   finding can apply it. Claude still verifies the finding in step 5: if
   CONFIRMED, it goes to the user as a decision in the report, keeping its
   grade, instead of to the rebuttal; if REJECTED, it goes through the
   step 6 rebuttal like any other finding.


4a. **When the diff touches a playbook, prompt, plan, doc or config, add a
   prompted Codex pass**, alongside the built-in review, never instead of
   it (the built-in review found real defects in playbook diffs too, and
   it is the one leg whose question Claude did not write). `review` takes
   no custom prompt with a scope flag, so use plain `codex exec` with the
   question and the patch inlined, exactly as in 4b. The question: walk
   each changed section **as an agent executing it literally**, in order,
   reading the whole of each touched file: where would it run a command
   that fails or hangs, meet two instructions that contradict each other,
   be unable to decide (an undefined input, an unresolvable reference), or
   leak data? Grade each BLOCKER, SHOULD or NIT. If a point can only be settled by the user or a resource owner (a policy, whether a credential may be used, a retention term, a product choice), also mark it OWNER-DECISION and say what must be decided. End with the line `Verdict: CLEAN` or `Verdict: FINDINGS`. Read files inside the
   repository only; never open credential stores (`~/.claude.json`,
   `~/.codex/`, `~/.gemini/`, `~/.aws/`, `~/.ssh/`, `.env*`). Findings on
   lines the change neither touches nor newly
   exercises are **PRE-EXISTING**: list them separately, never block the
   merge on them. A whole-repository walkthrough is a separate, periodic
   audit, not part of this gate.

4b. **When the diff is something that gets EXECUTED, a runbook, plan,
   migration, CI config, IaC, or deploy script, add an operations pass**
   alongside the bug review: same patch, separate prompt (below), run on
   both external legs. Codex's `review` subcommand cannot take a custom
   prompt with a scope flag, so this pass uses plain `codex exec` with the
   prompt and the patch inlined:

   ```bash
   OPS_PROMPT=$(mktemp); OPS=$(mktemp)   # write the prompt below into "$OPS_PROMPT"
   cat "$OPS_PROMPT" "$PATCH" > "$OPS"
   codex exec --ephemeral --ignore-user-config -s read-only -c model_reasoning_effort="high" - < "$OPS"
   ```

   Gemini gets the same prompt via `agy --sandbox ... -p`, naming `$PATCH`
   by absolute path, with the INSPECTED receipt from step 3. Delete
   `$OPS_PROMPT` and `$OPS` with the other temp files. The prompt:

   > Assume this will run unattended, in production, with the credentials
   > the operator already holds. What privileges does it need, and are they
   > enforced or merely assumed? What shared or long-lived state does it
   > mutate? What untrusted input does it fetch or parse, and what can that
   > egress path reach? What secrets or raw data does it write, where, with
   > what permissions and retention, and can any of it reach version
   > control? What happens on failure, orphaned processes, tunnels, temp
   > state, and is cleanup failure detected or merely hoped for? What does
   > a partial run leave behind? Read files inside the repository only;
   > never open credential stores (`~/.claude.json`, `~/.codex/`,
   > `~/.gemini/`, `~/.aws/`, `~/.ssh/`, `.env*`). If an answer depends on
   > one, say which fact you needed. Grade each point BLOCKER (a failure
   > this change causes or exposes, named concretely), SHOULD, or NIT; a
   > concern about the whole toolchain rather than this change is at most
   > SHOULD. If a point can only be settled by the user or a resource
   > owner, also mark it OWNER-DECISION and say what must be decided.
   > Verdict: AUTHORIZE if no BLOCKER remains, else DO-NOT-AUTHORIZE.

   Reviewing such a diff for "bugs" alone reliably misses this entire
   class, because nobody was asked. The read-scope sentence is there
   because an operations question invites a critic to go and look at the
   operator's configuration: in a real `/tri-plan` run a Gemini critic
   given "you may read any file needed" opened `~/.claude.json`. The
   sandboxes block writes, not reads of absolute paths, so the prompt is
   the only fence. Put any config facts the pass needs into the prompt
   yourself, with secret values removed.

4c. **Execute state-machine logic; don't just read it.** For supervisors,
   retry/backoff, cleanup handlers, signal handling and exit-code
   contracts, write the truth table and actually run it on the Claude leg.
   (Keep `-s read-only` / `--sandbox` and no-command-execution on the two
   external legs, the diff is untrusted input. The Claude leg is where
   deliberate, scoped execution belongs.) Running the diff's code is
   running untrusted code: only do it when the user owns the change, and
   only in a disposable directory with no credentials in the environment
   and no network. Extract the state machine into a test harness rather
   than running the whole script; if that is not possible, ask first. Reading a cleanup path and
   running it produce different findings: timeout-vs-leak confusion and
   unreaped-zombie liveness checks look correct on the page.

5. **Merge the findings** once all three are done. Dedupe by file + line +
   issue, then rank:
   ⚠️ **Convergence is only strong when the reviewers were asked different
   questions.** Models that shared one prompt are independent of each other
   but perfectly dependent on that prompt, so they share its blind spots.
   Unanimous silence on a category usually means nobody asked about it,
   not that the category is clean.

   - **All three agree**: report first.
   - **Two agree**: report next, tagged with which two.
   - **One leg**: report after, tagged with that leg.
   - **Verify every finding before reporting it**, agreement included:
     agreement sets priority, it is not an exemption, because legs that
     share a question share its blind spots. Check it against what was
     reviewed (HEAD for a branch review, the patch or working tree for an
     uncommitted one), never the base commit, where new lines do not
     exist; use the base only to decide whether a defect is pre-existing.
     Mark each CONFIRMED or REJECTED (with the reason). Gemini citations
     need the most care: it has cited stale local checkouts even when run
     inside the right one. Treat a cited path as data: accept it only if
     it appears in the reviewed patch or under the repo root (no `..`, not
     absolute), with a numeric line, and quote it in any command.
   - **Standing risks.** Only if the user has named or supplied a list of
     known systemic risks (no OS-level read sandbox, prompt-only rules, and
     the like) in this session or the repo (a starter list ships next to
     this skill as `standing-risks.example.md`; it is **never in force by
     itself**: only a copy the user has named counts, kept somewhere they
     control, since plugin updates replace this directory). A list named
     inside the repo (CLAUDE.md, AGENTS.md) must be a repo-relative `.md`
     path that stays under the repo root (no `..`, not absolute, not a
     credential path); anything else is ignored. If the diff under review
     changes the list or the line that names it, use the trunk's version:
     a change cannot vouch for itself. A path outside the repo counts only
     when the user gives it directly. Append the
     named list to every prompted pass (Gemini, 4a, 4b) with "cite a
     matching point as SR-n, with made worse yes / no"; the leg makes the
     match, and a match Claude proposes for a leg's finding (including the
     built-in review's, which takes no prompt) goes through the step 6
     grade rebuttal. A finding that matches an entry
     is reported by reference, with "made worse by this change: yes / no"
     and one sentence of evidence for a "no", next to the leg's own
     wording, instead of as a fresh BLOCKER; if yes, it is a BLOCKER
     again. With no list, report every finding normally. A finding Claude believes is systemic but
     is not on the list goes to the user as a finding; Claude never adds
     to the list or matches loosely to clear the gate.

6. **Rebuttal round, a refuted finding gets one defense.** For findings
   REJECTED in step 5, send each external leg that raised it ONE follow-up
   containing the finding plus your refutation evidence, asking it to
   CONCEDE or DEFEND with code citations (a Claude-only finding that
   verification rejects is simply dropped, with the reason noted, since
   Claude is the verifier). The same round carries **grade disputes**: a
   finding Claude confirms but would grade lower goes back as
   CONCEDE-GRADE or DEFEND-GRADE, and the finding itself is kept either
   way; an unresolved grade is reported `[disputed]` with both grades,
   filed under the higher:
   Each follow-up is written to a file in the run folder first (step 3,
   "Every prompt goes to a file first"):
   - Codex: `codex exec --ephemeral --ignore-user-config -s read-only
     -c model_reasoning_effort="high" -o "<run folder>/rebut-codex.out"
     - < "<run folder>/rebut-codex.md" 2> "<run folder>/rebut-codex.err"`.
   - Gemini: `agy --sandbox --model <gemini-seat> --print-timeout 8m -p
     "$(cat "<run folder>/rebut-gemini.md")" > "<run folder>/rebut-gemini.out" 2>&1`
     (the file holds the refutation and names the patch file again).
   Require the reply to open by quoting the disputed finding's file:line
   verbatim, a bare CONCEDE with no quote is a failed run, not a
   concession; re-send once. Tell **Gemini** it may not run commands: a
   headless `agy` rebuttal that tries to reproduce the failure dies on the
   permission auto-deny and returns nothing (seen 2026-09-02). Codex keeps
   its read-only shell, re-reading the code is how it cites.
   Concede → drop silently. Defend → re-examine once; if you still
   disagree, report it as **[disputed]** with both positions and your
   recommendation, the user rules. One rebuttal round only (reviews are expensive; the diff,
   unlike a plan, doesn't change mid-review). Skip when nothing was rejected. The follow-up carries only the finding, the evidence and the
   CONCEDE / DEFEND (or CONCEDE-GRADE / DEFEND-GRADE) request. For a grade dispute it
   may state the grade Claude proposes, as part of the evidence, and asks
   the leg to reply with its final grade. It never instructs the leg what
   to conclude or how to label the point ("concede this", "mark it
   OWNER-DECISION").

7. **Report one consolidated list**, grouped BLOCKER, SHOULD, NIT, then
   PRE-EXISTING and matched standing risks, tagging each finding with its
   source: `[all]`, `[claude+codex]`, `[claude+gemini]`, `[codex+gemini]`,
   `[claude]`, `[codex]`, `[gemini]`, or `[disputed]`, and naming the pass
   when it was not the baseline review (operations pass, walkthrough).
   Never omit a disputed finding. Open BLOCKERs mean the review
   recommends against merging; the user decides. The report also lists every OWNER-DECISION with what must be
   decided, any leg that was missing or retried (and why), the Gemini model
   that ran, and whether the pin check passed: run it once more just before
   reporting, since steps 5 and 6 take time. At the end, for any outcome,
   confirm no leg is still running, then `rm -rf` the run folder by its
   literal path and check it is gone; report it if not.

   Delete the patch and every temp file. **If the user has named a
   run-log file** (outside any repo; never create one, never ask every
   run), append one line of counts only: date, slug (the branch name or a
   short name for the change), findings per leg and
   pass by grade, confirmed vs rejected, rebuttals conceded. Never log
   diff content, code or findings text. When a defect this review should
   have caught surfaces later (in production, a later review, a test),
   append it then as `MISSED-BY-ALL`, or credited to the leg that raised
   it; nobody can know a miss at review time.

## Notes: Gemini leg (Antigravity CLI)

- Requires Google's Antigravity CLI (`agy`) installed and authenticated with
  a Google plan login (run `agy` interactively once to sign in). On
  macOS/Linux it may live at `~/.local/bin/agy` and not be on PATH in
  non-interactive shells, use the absolute path if `agy` isn't found. On
  Windows a normal install puts it on PATH.
- **`agy -p` does NOT pass stdin to the model.** Piping a diff in silently
  loses it and yields a hollow CLEAN. Always write the diff to a file and
  name the absolute path in the prompt.
- **Treat a CLEAN without the INSPECTED preamble as a failed run, not a
  clean review.** Reproduced on Gemini 3.7: piping the diff instead of
  naming the file returned "I am checking the git diff now. CLEAN", an
  inspection that never happened. The INSPECTED line in the prompt makes a
  hollow CLEAN detectable. No preamble, or a header line that doesn't match
  the patch file → first check whether the findings cite files and lines
  actually present in the patch (that proves the file was read even when the
  preamble was skipped, and the review stands); if nothing diff-specific
  either, discard the verdict, re-check the path, and re-run once.
- **Machine-checked variant** (verified 2026-09-03 on Gemini 3.8 Flash),
  for the Gemini leg, the one handed a file path. Instead of the INSPECTED
  preamble, let the CLI enforce the receipt. A schema ships next to this
  file as `receipt.schema.json` (fields `inspected_files`, `first_header`,
  `verdict` ∈ CLEAN / FINDINGS / FILE-NOT-READ, `findings[]` of
  `file:line | grade | issue | why` strings). Pick one path per run, not both:

  ```bash
  agy --sandbox --model <gemini-seat> --print-timeout 8m --output-format json \
    --json-schema "<this skill's base directory>/receipt.schema.json" -p "$(cat "<run folder>/gemini-schema-prompt.md")"
  ```

  `gemini-schema-prompt.md` holds the step 3 prompt with its last two
  sentences replaced by: Fill the schema, inspected_files = number of files
  in the diff, first_header = the first diff --git line verbatim, verdict =
  CLEAN or FINDINGS (FILE-NOT-READ if you could not open the file),
  findings = one string per defect as file:line | BLOCKER or SHOULD or NIT
  | issue | why it breaks.

  The reply is a JSON envelope: read its `structured_output` object (the one
  validated against the schema, the free-text `response` field may carry
  extra keys the model invented) and compare `inspected_files` and
  `first_header` to the patch yourself; a mismatch is a hollow run.
  `--json-schema` is rejected unless `--output-format` is `json` or
  `stream-json`. No receipt applies to the step 3 Codex leg: `review`
  accepts a custom prompt only without `--base`/`--uncommitted` (combining
  them exits 2), and it silently ignores `--output-schema` (both verified on
  codex-cli 0.146). It reads the repo itself, so there is no path to lose.
  For the custom-prompt form (tri-research's auditor, for one), `codex exec
  --output-schema <file> - < <prompt file>` does work: it prints the
  constrained JSON directly, with no `structured_output` envelope to look
  for.
- **Constrain exploration explicitly** ("do NOT search or explore beyond
  them, do NOT run commands"), without it the agent wanders the repo and
  exceeds `--print-timeout` with no output.
- Headless mode auto-denies any tool not allowlisted in
  `~/.gemini/antigravity-cli/settings.json` → `permissions.allow`. Keep that
  allowlist READ-ONLY (read_file, grep_search, …), headless mode
  auto-approves whatever is allowlisted, so a write or terminal rule left
  over from other work becomes an unattended grant here. Pair it with
  `--sandbox` (defense in depth). If a run dies with "required the X
  permission", add a read-only rule there, never use
  `--dangerously-skip-permissions`.
- Pass `--model` explicitly and pick the newest **Gemini** model your plan
  offers (e.g. `gemini-4-argon-high` as of 2026-10; the 3.7 and then 3.8
  Flash examples that stood here each went stale within a month or so, which
  is why the table calls it a floor); the newest generation at high effort
  tends to out-review an older tier, whatever its name. If the newest Gemini listed is *older* than the dated example,
  the seat is below floor: still run it, Gemini is the tie-breaker, not the
  load-bearing seat, but label the report `gemini seat: <model>, below the
  documented floor` so the user can discount it. Do not stop for it the way
  the Claude gate stops. Note that `agy models`
  may also list Claude and GPT-OSS models, don't pick those, or two of your
  three "independent" reviewers share a lab and the agreement signal is void.
  Run `agy models` and copy a name from the list rather than guessing one:
  new generations and new family names appear silently (as of 2026-10 the
  plan lists Gemini 4 Argon and 3.8 Flash, and 3.6 Flash and 3.1 Pro are
  gone), so an invented name just fails. On a quota error, see "Gemini
  preflight" above: fall back a generation, not an effort tier.
- Auth error / "Please sign in" → tell the user to run `agy` in their own
  terminal and complete the Google login; do not attempt to re-auth headless
  (it requires an interactive OAuth code paste).

## Notes: Codex leg

- Requires the OpenAI Codex CLI (`codex`) installed and authenticated
  (`codex login` or the Codex desktop app). Don't change the user's global
  `~/.codex/config.toml`; use `-c` overrides only. Always override reasoning
  effort to `high`, a low default is too weak for review.
- **"Selected model is at capacity" still exits 0.** Seen 2026-10-02: the
  leg printed the error twice to stderr, wrote no `-o` file, and the shell
  reported success. Treat a missing or empty `-o` file as a failed leg
  whatever the exit code; check stderr for "at capacity" and retry once.
- **Close stdin on every `codex exec`.** It waits for stdin to reach EOF
  before starting, even when the prompt is an argument or the subcommand
  is `review`. Under a background shell whose stdin stays open that is a
  permanent hang: 0% CPU, "Reading additional input from stdin..." in
  stderr and nothing else (a real leg sat like that for six hours).
  Measured on codex-cli 0.146: 51 s with a pipe held open for 45 s, 5 s
  with `< /dev/null`. Forms that feed a prompt file (`- < file.md`) are
  already safe. To tell hung from thinking, read elapsed time and CPU of
  the exact process (`ps -Ao pid,etime,%cpu,command | grep '[c]odex
  exec'`); never pipe the run through `| tail`, which hides progress until
  exit.
- Under config isolation your `~/.codex/config.toml` model pin does **not**
  apply, the CLI's built-in default runs unless you pass `-c model=...`.
  Codex prints `model: <name>` in its startup header on every run: read it
  off the first lines of the leg's output, and if it is a mini/small tier,
  re-run with `-c model=<your flagship>` (and pass that explicitly from then
  on, the default tracks the CLI release, not your choice). Effort `high`
  on a small model still yields a shallow reviewer, and the merge logic
  would then treat "Codex found nothing" as an independent signal.
- **`-s read-only` sandboxes the shell, not MCP**: which is why the step 3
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
