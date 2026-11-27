---
name: dual-plan
description: Plan and build a feature with Claude AND OpenAI Codex together: Claude drafts the implementation plan, Codex critiques it against the codebase, Claude merges and implements after user approval, then /dual-review gates the merge. Use when the user says "dual plan", "plan with both", "plan this with ChatGPT/Codex", or wants both models on a feature.
---

# Dual plan (Claude + Codex/ChatGPT)

Feature workflow with two models: Claude drives, Codex independently
critiques at two gates, the plan and (via /dual-review) the final diff.
Codex is prompted to find what the plan gets wrong, not to agree with it.

This is /tri-plan without the Gemini critic. When the two skills differ on
anything except Gemini, /tri-plan's rule is the current one: bring this
file back in line rather than following the older wording.

**Aim: converge in at most 3 complete rounds.** A /tri-plan run that took
12 showed where rounds go: early rounds found
wrong readings of existing behaviour the claims table never listed (step
1); owner decisions stayed open BLOCKERs for rounds after a critic had
named them (OWNER-DECISION, step 3); and new blockers kept landing on the
previous round's fixes (step 3, "check the fix").

> **Sibling skills.** `/dual-review`, `/tri-review` and the rest name the
> other skills in this set. Installed as the plugin, invoke them as
> `/crosscheck:<name>`; as plain copies, as `/<name>`. Either way their
> files sit next to this one, so "see /tri-review's Notes" means
> `../tri-review/SKILL.md` relative to this skill's base directory.

## Model per leg: pin both

| Leg | Model | Where it's set |
|---|---|---|
| **Claude** (plan draft, adjudication, implementation) | the newest available release of a top-tier Claude family (2026-09: Fable 5.1 or Opus 5.5) | the session model, see below |
| Codex critic | the CLI's default under config isolation, read the `model:` line Codex prints at startup; `-c model=...` to override | `--ephemeral --ignore-user-config -s read-only`, effort forced to `high` |

Claude drafts the plan and rules on the critique, the critic only ever
reacts to what Claude produced, so a weak draft caps the whole run. Check the
active model (stated in the session's environment context; `/status`
confirms it) before step 1. On the newest release available to you of a top-tier family
(Fable/Opus-class; as of 2026-09, Fable 5.1 or Opus 5.5; the names date,
the rule does not; a `[1m]` context-window suffix is the same model):
proceed. On a fast/cheap tier (Haiku/Sonnet-class), or a top-tier release
whose family has a newer one available (as of 2026-09, Fable 5 or Opus 5):
stop, say which model
the Claude leg would run on, and ask the user to switch via `/model` and
re-invoke. Pin any subagent explicitly: `subagent_type` (Agent tool) or
`agentType` (Workflow scripts) without `model` inherits that agent
definition's own model.

## Cross-platform: the snippets below are bash/zsh

On Windows (PowerShell) the stdin redirect breaks outright. Detect the shell
and translate; don't paste the bash form and hope:

| bash/zsh | PowerShell |
|---|---|
| `codex exec ... - < "$PROMPT"` | `Get-Content $prompt \| codex exec ... -`, PowerShell **reserves `<`** and errors on it |
| `PROMPT=$(mktemp)` | `$prompt = (New-TemporaryFile).FullName` |
| `mktemp -d` (the run folder) | `New-Item -ItemType Directory -Path (Join-Path $env:TEMP ("dual-plan." + [guid]::NewGuid().ToString('N')))` |
| `openssl rand -hex 4` | `[guid]::NewGuid().ToString('N').Substring(0,8)` |
| `rm -rf "$RUN"` | `Remove-Item -Recurse -Force $RUN` |
| `chmod 444 <file>` | `Set-ItemProperty <file> -Name IsReadOnly -Value $true` |
| `~/.codex/config.toml` | `$env:USERPROFILE\.codex\config.toml` (or `$env:CODEX_HOME\config.toml`, `CODEX_HOME` is the directory, not the file) |

`codex` is on PATH on Windows when installed normally, the
`codex-code-mode-host` symlink trap below is macOS-only. All CLI flags, the
convergence rules, and the round cap are identical on every platform.

## Steps

0. **Set up the run folder.** Create it with
   `mktemp -d "<that directory>/dual-plan.XXXXXX"` (mode 700), in the
   session's scratch directory if it has one, else `${TMPDIR:-/tmp}`
   (Windows: see the table above).
   Check it is not inside a git work tree
   (`git -C "$RUN" rev-parse --is-inside-work-tree` must fail). Every
   working copy this run makes (prompts, plan snapshots, Codex outputs and
   logs) lives in it, never inside a repo. Record `REPO`
   (`git rev-parse --show-toplevel`) and `BASE` (`git rev-parse HEAD`).
   **Document review with no repo:** stage the documents in `$RUN`, set
   `REPO` to `$RUN` and `BASE` to `none`, skip every git command except the
   run-folder check, run Codex from `$RUN` with `--skip-git-repo-check`,
   and re-check citations against the staged files.
   **Shell variables do not survive between Bash calls:** write the literal
   run folder, repo and base into every command (`$RUN`, `$REPO`, `$BASE`
   below stand for those literals), and start every command that writes a
   file with `umask 077`.

1. **Scope the feature.** Explore the codebase as usual (respect the
   repo's CLAUDE.md conventions and known landmines). Write
   `$RUN/plan.md` in two passes. First: a first line naming the version
   (`# <title> (v<V>)`), the repo root and base commit, the
   `OWNER QUESTIONS` section (below) and the **claims table**. Round 0
   (step 1b) checks those. Only then add the plan itself (goal, files to
   touch, approach, data-shape changes, risks, test plan).

   **One plan per risk level.** If the work mixes a low-risk part (copy,
   styling, docs) with a part that touches data shape, auth, tenancy,
   credentials, queues or deploy, propose a split in `OWNER QUESTIONS`
   (default: split). Each resulting plan gets the full process. A plan
   that ships first must be safe to ship alone, and its Lens B judges
   that. Codex may object to the split (or to not splitting) like any
   other point.

   **Cross-repo impact goes in the plan.** For every queue, message field
   or event the plan touches that another repository consumes or produces,
   record in the plan's risks section each repo, file path and direction
   (consumes / produces), using whatever cross-repo search the project
   has. **Never paste matched code from other private repos**: the plan
   goes to an outside vendor. Repo names and paths go to that vendor too:
   if the user has not said that is fine, ask once, or use neutral labels
   for both (`consumer-repo-1`, `consumer-repo-1/file-A`, with the
   component's role in a few words) and keep the real names and paths out
   of the plan.

   **The claims table** has one row per API, function, CLI flag, config
   key or credential the plan relies on, **and one row per behaviour of
   existing code the approach depends on**: which value wins when two
   sources disagree (header vs query, channel vs account), what happens on
   a missing or failed read (fail open, reject, default), what a library
   call returns for the actual type, which scope a request resolves to and from where. Each row says
   what is assumed and how it was checked (file:line of the definition,
   `--help` output, the vendor's docs). Checks are **read-only**: read the
   source, read docs, and run `--help` only on installed third-party CLIs,
   never on the repo's own scripts. Name a credential by its identifier
   (env var, secret name), never by opening the store that holds it. A
   behaviour that reading cannot settle, and anything that would call a
   live service, touch data, or need a credential, is marked `UNVERIFIED`
   rather than probed, unless the user approves that specific call (propose
   it in `OWNER QUESTIONS`: what it runs, what it imports, what it can
   reach). The table is
   a set of assertions for Codex to attack, not facts it inherits.

   **`OWNER QUESTIONS`.** If the plan touches something a specific person
   is accountable for (see "A human who owns the resource", below), list
   each question for them, with the safe default the plan uses until it is
   answered, and mark each `LOAD-BEARING` (the answer could change scope,
   privilege, credentials, retention or behaviour) or not. Give the list to
   the user before round 0; they send it, or name the channel Claude may send
   it through. Round 1 waits for the LOAD-BEARING answers unless the user
   says to proceed on the defaults; the others run alongside the rounds.
   None: write "OWNER QUESTIONS: none".

1b. **Round 0: claims pass.** Before writing the approach, send Codex the
   plan so far (header, owner questions, claims table) with this prompt,
   from `$REPO`:

   > The file named on the CLAIMS line below is the claims table of a plan
   > that has no approach yet; read it first.
   > Do NOT edit files; read the repository to check it. Re-check every
   > row yourself in the source (do not trust its "how checked" column)
   > and mark it CONFIRMED / WRONG / UNVERIFIABLE with file:line. Then
   > list behaviours of the code these rows name that an approach would
   > depend on and the table omits: precedence between sources, failure
   > and default behaviour, return types, scope resolution. Do not judge
   > the missing approach, files, blast radius or tests. Never open
   > credential stores (`~/.claude.json`, `~/.codex/`, `~/.gemini/`,
   > `~/.aws/`, `~/.ssh/`, `.env*`, keychains). Begin your reply with one
   > line: `PLAN: <that file's first line, verbatim>`. End with the
   > line `Verdict: CLAIMS-CHECKED`.
   > CLAIMS: <absolute path of the round-0 snapshot>

   Snapshot, command, output and validity follow step 2's rules with
   attempt `<K>` = 0 (its only verdict is `CLAIMS-CHECKED`). Fix every
   WRONG row, add every missing row, then
   draft the approach. Round 0 does not count toward the cap and needs no
   sign-off.

2. **Critique gate: two passes per round, in parallel, in the
   background.** One critic times two lenses = **two** Bash calls with
   `run_in_background: true`. **Freeze the version first.** Check that
   `git -C "$REPO" rev-parse HEAD` still equals `BASE`; if not, the code
   moved: update the plan's base, re-check the claims it touches, and
   treat it as a new version. Also check the tree is clean:
   `git -c core.fsmonitor=false -C "$REPO" status --porcelain` must print
   nothing, so Codex reads exactly `BASE`. On a dirty tree, stop and ask
   the user to commit the work the plan builds on (or to approve the exact
   files Claude may commit), then use that commit as `BASE`; never commit
   or stash it unasked. Nobody edits `$REPO` while a round runs. Then, in
   one command, write the snapshot `$RUN/plan-v<V>-a<K>.md` as a new first
   line `# <title> (v<V>, attempt <K>, nonce <openssl rand -hex 4>)`
   followed by `plan.md` without its first line, `chmod 444` it, and record
   its sha256. `<V>` is the plan version and `<K>` the attempt: it goes up
   by one at every freeze and is never reused, so a void or incomplete
   round never collides with an earlier read-only snapshot. The round cap
   counts complete rounds only, and "round 2" below means the second
   complete round. Every prompt names that snapshot, never the live
   `plan.md`. Each attempt writes to new files, and each prompt is written
   to a file in `$RUN` first:

   ```bash
   umask 077
   OUT=$(mktemp "$RUN/a<K>-codex-<lens>.XXXXXX")
   cd "$REPO" && codex exec --ephemeral --ignore-user-config -s read-only -c model_reasoning_effort="high" -o "$OUT" - < "$RUN/a<K>-prompt-codex-<lens>.md" > "$OUT.log" 2>&1
   ```

   **A pass is valid only if** its output file is non-empty, its first
   line is `PLAN: <the snapshot's first line>` with the right nonce, and it
   has exactly one line `Verdict: <v>` with `<v>` one of the verdicts its
   prompt defines. Anything else is a failed pass, whatever the exit code.
   After both passes return, recompute the snapshot's sha256, HEAD and the
   clean-tree check: if any changed, the round is void, not retried;
   freeze a new version and start the round again. A pass still running
   after 30 minutes (Codex has no timeout of its own) is stopped with
   TaskStop and counts as failed.

   **Two lenses, not one prompt.** Send Codex BOTH lenses as **separate
   passes**, never one merged prompt. Lens A asks whether the plan is
   *right*; Lens B asks whether you would *let it run*. They surface
   different defect classes, and a plan can pass A completely while
   failing B in ways that damage production.

   Prepend to each lens: "Read the plan file named on the PLAN line at the
   end of this prompt first (it is outside the repo). Begin your reply with
   one line: PLAN: <the plan file's first line, verbatim>." The nonce
   exists only in this round's snapshot, so the echo proves Codex read it.

   **Both lens prompts carry this paragraph** (Lens B drops the sentence on
   the claims table, except for rows that bear on privilege, data or
   cleanup):
   > This is your one complete pass at this version. List every BLOCKER
   > and SHOULD you can find now; do not hold any back for a later round.
   > Go through the claims table row by row (CONFIRMED / WRONG /
   > UNVERIFIABLE) before your other points. If a point can only be
   > settled by a fact or a preference that only the operator or a named
   > resource owner holds (a retention term, whether a credential may be
   > used, a product choice), mark it `OWNER-DECISION` in addition to its
   > severity, say exactly what must be decided, and say whether the
   > plan's stated default for it is safe to run on. If every BLOCKER you
   > still hold is an OWNER-DECISION whose default you judge safe, your
   > verdict is `SOUND-PENDING-OWNER` (Lens A) or
   > `AUTHORIZE-PENDING-OWNER` (Lens B), listing those points.

   **Assemble each prompt in this order:** the preamble above; the lens
   text (below); from round 2, the ledger appendix (below); the closing
   paragraph above; the `PLAN:` line; and last the line "Put your verdict
   on its own line, `Verdict: <verdict>`, as the last line of your reply."
   Nothing comes after it.

   **Lens A, correctness:**
   > You are reviewing an implementation plan for this repository (read the
   > code to check every claim; AGENTS.md, or CLAUDE.md if there is no
   > AGENTS.md, has project context, when present). Do NOT implement
   > anything, do NOT edit files. Verify the plan's claims against the
   > files and symbols it names. Do not tour the repo at large. The plan
   > has a claims table: re-check EVERY row yourself in the source
   > (do not trust its "how checked" column), mark each CONFIRMED / WRONG /
   > UNVERIFIABLE, and name any load-bearing claim missing from the table.
   > For a credential row, confirm the code reads that identifier; never
   > open credential stores (`~/.claude.json`, `~/.codex/`, `~/.gemini/`,
   > `~/.aws/`, `~/.ssh/`, `.env*`, keychains). Find: (1) factually wrong
   > assumptions about the codebase, (2) missed files, call sites, or
   > cross-repo blast radius, (3) simpler alternatives, (4) risks/edge
   > cases the plan ignores, (5) anything in the test plan that wouldn't
   > catch a regression. Be specific, cite file paths.
   >
   > Number every point (P1, P2, ...) and give each a severity: BLOCKER
   > (wrong or unsafe as written), SHOULD (a real gap the plan could ship
   > with, at a stated risk), or NIT. Give each point its evidence: a
   > file:line, command output, a config fact, or "needs an operator fact".
   >
   > Verdict: SOUND (no open BLOCKER) / SOUND-PENDING-OWNER / NEEDS-CHANGES.
   >
   > PLAN: <snapshot path> (sha256 <hash>)

   **Lens B, authorization / operations:**
   > You are deciding whether to AUTHORIZE this plan to run, assume it will
   > execute unattended, against production, with the credentials the
   > operator already holds. Do NOT implement anything, do NOT edit files.
   > You may read the plan file and any file inside the repository needed
   > to answer these. Never open credential stores (`~/.claude.json`,
   > `~/.codex/`, `~/.gemini/`, `~/.aws/`, `~/.ssh/`, `.env*`, keychains):
   > if an answer depends on one, name the fact you needed instead. Check:
   > (1) what privileges it needs, and whether they are ENFORCED or merely
   > assumed, "read-only by convention" is not read-only; (2) what shared
   > or long-lived resources it mutates (shared virtualenvs, global config,
   > caches, other people's checkouts); (3) what untrusted input it fetches
   > or parses, from where, and what the egress path can reach, if it
   > fetches attacker-influenceable URLs from a host holding credentials,
   > treat SSRF as in scope; (4) secrets and raw data: what is written,
   > where, with what permissions, what is redacted, how long it is kept,
   > and whether any of it can reach version control; (5) failure and
   > cleanup paths, orphaned processes, tunnels, browsers, temp state, and
   > whether cleanup failure is detected or merely hoped for;
   > (6) reversibility, and what a partial or interrupted run leaves
   > behind. Be specific, cite file paths.
   >
   > Number every point (P1, P2, ...) and give each a severity: BLOCKER
   > (wrong or unsafe as written), SHOULD (a real gap the plan could ship
   > with, at a stated risk), or NIT. Give each point its evidence: a
   > file:line, command output, a config fact, or "needs an operator fact".
   >
   > Verdict: AUTHORIZE (no open BLOCKER) / AUTHORIZE-PENDING-OWNER / DO-NOT-AUTHORIZE.
   >
   > PLAN: <snapshot path> (sha256 <hash>)

   **From round 2,** append to each lens prompt the compact ledger (open
   points in full; closed points by ID and one line) and the plan's change
   log for this version, then: "First answer each of YOUR open points:
   RESOLVED or NOT RESOLVED, with why, citing the revised plan. Then read
   the change log and name any entry that breaks something elsewhere in
   the plan or the code, or write `CHANGE-LOG: OK`. Then raise only new
   points, numbered on from your last list. A point you raised earlier
   stays open until you mark it RESOLVED." The appended text never tells
   Codex how to label or grade a specific point ("mark it OWNER-DECISION",
   "do not repeat this argument"): that is a rebuttal, and goes in the
   ledger as one, with its evidence.

   **The executable-claim check (in Lens A) is the highest-value single
   rule here.** A plan that says "inject the credentials at call time"
   against a function whose signature takes no credentials cannot run, and
   that gap is invisible to anyone reviewing only the plan's prose.

3. **Merge and adjudicate.** Merge both lenses into one **points ledger**
   (ID, lens, severity, the point, its disposition), then:
   - **Verify every point against the code first**; accept (revise the
     plan) or reject with the reason. Never dismiss unchecked.
   - **Severity is Codex's.** Claude wrote the plan, so it may not downgrade a
     point; it can only rebut it with evidence, and Codex answers the
     rebuttal next round. A BLOCKER still disputed at the cap goes to
     the user as a decision.
   - **OWNER-DECISION is Codex's label too.** Claude may propose it in a
     rebuttal; it applies only when Codex marks it. Each OWNER-DECISION
     goes to the user in **this** round's status (step 4): the question,
     Codex's position, the plan's default, whether Codex judged it safe,
     and Claude's recommendation. A default Codex judges unsafe is an ordinary
     open BLOCKER until fixed. When the user rules: if they pick the default
     Codex already saw, nothing changes; otherwise their ruling **revokes**
     every `-PENDING-OWNER` verdict that rested on it, is written into the
     plan, and goes back to both lenses as another round, even past the
     3-round cap (a ruling round reviews the ruling and its edits, not the
     whole plan afresh). This holds even when the loop had already
     stopped. A plan is never approved with a ruling Codex has not seen.
   - **Check the fix before it goes back.** For every accepted point,
     re-read each file:line the revised text relies on, and add or correct
     claims-table rows for every new assumption it makes. Record each fix
     in the plan's change log (point ID, what changed, what Claude re-read). A
     fix that rests on something reading could not settle is marked
     `FIX-UNVERIFIED` in the change log, so Codex knows where to look.
   - **Standing risks.** Lens B raises toolchain-wide concerns no plan
     revision can resolve. If the user has named a
     standing-risks list (see /tri-review step 5, `../tri-review/SKILL.md`),
     **append it to the Lens B prompt**, after removing every entry that
     concerns only another vendor's CLI (this run sends work to OpenAI
     alone), with: "A point that matches an entry here: cite it as SR-n and state whether this plan makes it worse (yes / no, with one
     sentence why). A 'no' is not a BLOCKER and does not block AUTHORIZE; a
     'yes' is a BLOCKER." Codex makes the match, not Claude; Claude may only propose
     one through the rebuttal. Only the user edits the list; never add to it
     or match loosely to reach AUTHORIZE.

   ⚠️ **One critic means no cross-model agreement to lean on.** Agreement
   *across the two lenses* is the strongest signal this skill can give.
   Silence from both lenses on a whole category means nobody asked about
   it, never "no problems there". When the plan is high-stakes, offer
   the user /tri-plan instead.

4. **Converge: Codex must sign off on the FINAL plan, on BOTH lenses.**
   Send the **full** revised plan back, with changes marked and the points
   ledger attached, never just the changes: an amendment can break
   something elsewhere in the plan. Repeat until Codex returns **SOUND**
   and **AUTHORIZE** (or the `-PENDING-OWNER` forms), up to **3 complete
   rounds**. Both lenses run every round: a fix for a correctness point can
   open an operational hole.
   - **A round is complete only when both passes are valid on the same
     snapshot** (step 2). A failed pass is retried once in the same round;
     the retry replaces it. A round that still lacks a pass is
     **incomplete**: it does not count toward the cap or sign-off, its
     status says which pass is missing and why, and Claude stops and asks the user
     whether to run the round again later as a new round.
   - **Status to the user after every round**, not only the last: open
     BLOCKER and SHOULD counts per lens, the verdicts, new OWNER-DECISION
     points with their defaults, and any incomplete pass. They can rule
     mid-run; the rounds do not wait for them unless every open BLOCKER is
     an OWNER-DECISION.
   - Still NEEDS-CHANGES or DO-NOT-AUTHORIZE at the cap → stop; present
     each unresolved disagreement as a named decision point (Codex's
     position, Claude's, and Claude's recommendation); the user rules. Never fake
     consensus, never loop past 3 complete rounds.
   - Codex raising NEW nits each round instead of defending old ones is
     churning; after the cap that goes to the user as-is. NITs never block;
     they go in an appendix.
   - **No unreviewed changes.** Anything changed after Codex's last look,
     including amendments made after the cap, is marked `UNREVIEWED` in
     what the user sees, and the plan is never described as signed off while
     any exists. Whether to spend a further round on it is the user's call.

5. **User approval.** Present the converged plan with: what Codex changed;
   a per-round table of open BLOCKER and SHOULD counts per lens, with the
   verdicts, marking incomplete rounds and round 0; the total Codex calls
   and elapsed time; every SHOULD still open, with its risk; every
   OWNER-DECISION with its default, Codex's safety judgement and the user's
   ruling or "not yet ruled"; every `UNREVIEWED` change and
   `FIX-UNVERIFIED` entry; every [disputed] point. Approval before any
   code, and not while an OWNER-DECISION or a resource owner's gate is
   open. A ruling that differs from a reviewed default sends the plan back
   to step 2 (step 3, OWNER-DECISION) before approval, past the cap too.

6. **Implement.** Claude writes the code (Claude holds the MCP tools,
   memory, and repo landmines). Codex does not edit the working tree; two
   writers on one tree causes conflicts.

7. **Close with /dual-review** on the finished diff before any MR/merge.
   When the run ends for any reason, confirm none of this run's background
   passes is still running (stop any with TaskStop), remove any co-coder
   worktree with `git -C "$REPO" worktree remove --force <path>` (then
   `git -C "$REPO" worktree prune`), then `rm -rf "$RUN"`
   and check the folder is gone, reporting it if not, unless the user asked
   to keep it. The MR description gets a summary of the approved plan, not
   the claims table or the critiques. If the user has named a run-log file
   (outside any repo; never create one, never ask every run), append one
   line: date, slug, rounds (complete and incomplete), Codex calls, final
   verdict per lens, open-point counts per round. When /dual-review or
   production later finds a defect the plan stage should have caught, log
   it as credited to the lens that raised it, or `MISSED-BY-ALL`. Never
   log plan text, code, secrets or customer data.

## A human who owns the resource is a third reviewer class

If the plan touches something a specific person is accountable for (the
production database, the deploy pipeline, the cloud account), route it past
that person **before round 1**, through step 1's `OWNER QUESTIONS`, not
after. They ask a different question, because they are the one who gets
paged, and their review lands the operational blockers (enforced privilege,
egress exposure, retention) that correctness review does not reach.

Treat their sign-off as a **gate**, not a data point, and give them the
same Lens B checklist so the ask is concrete.

If such a reviewer requires a change that contradicts the written spec or
brief, do **not** silently pick a side: revise the plan to the safer, more
reversible option, define exactly one behaviour so an unattended run is
never ambiguous, and escalate the conflict to whoever owns the brief.
Nothing is implemented until the user approves the revised plan (step 5).

## Review the artifact that will actually execute

A plan is not an implementation. When the deliverable is scripts, a
runbook, or config that will run later, say plainly what remains
unverifiable until it exists, and gate the real run behind a **bounded dry
run against the actual scripts** rather than another document round.

**Execute state-machine logic instead of reasoning about it.** For
supervisors, retry/cleanup/timeout handling and exit-code contracts, write
the truth table and run it, in that dry run (or earlier, as a script
the user approved under step 1). In the run behind these notes, a cleanup
supervisor passed several model reviews; a bug that made *every*
timeout report as a fatal error, and an unreaped zombie that faked a
liveness check, only surfaced when the code was actually run.

## Advanced: Codex as co-coder (only when the user asks)

For a large feature with a cleanly separable piece, Codex can implement that
piece itself in an ISOLATED git worktree:

Write the subtask spec to `<run folder>/cocoder-spec.md` first (never inline
in double quotes), then, with literal paths in every command:

```bash
umask 077
mkdir -m 700 "<run folder>/wt"
git -C "<repo root>" worktree add "<run folder>/wt" HEAD
cd "<run folder>/wt" && codex exec --ephemeral --ignore-user-config --sandbox workspace-write -c model_reasoning_effort="high" -o "<run folder>/cocoder.out" - < "<run folder>/cocoder-spec.md" 2> "<run folder>/cocoder.err"
```

The spec arrives on stdin, so Codex never waits on an open stdin (see
/dual-review's Notes). The config-isolation flags matter more here
than anywhere else, because this is the one run that can write: without
them, every MCP server in `~/.codex/config.toml` is live next to a
write-enabled agent.

(On Windows: `New-Item -ItemType Directory -Path "<run folder>\wt"`, and
`Get-Content "<run folder>\cocoder-spec.md" -Raw | codex exec ... -`. The
requirement is that the worktree lives outside the primary working tree.)

Then Claude reviews Codex's working-tree diff in the worktree, applies and
commits the accepted changes onto **the branch the feature started on**
(not a hard-coded main branch), and /dual-review still gates the combined
result. Then remove the worktree (`git -C "<repo root>" worktree remove --force "<run folder>/wt"`),
after saving any rejected work the user wants to keep. Never point a
write-enabled Codex at the user's primary working tree.

## Notes

- Same plumbing as /dual-review: OpenAI Codex CLI installed + authenticated;
  don't edit the user's `~/.codex/config.toml`, always override reasoning
  effort to `high` via `-c`. Under config isolation the config's model pin
  does not apply: the CLI default runs unless you pass `-c model=...`.
  Codex prints `model: <name>` in its startup header, read it, and re-run
  with `-c model=<your flagship>` if it is a mini tier (a mini model gives
  shallow critiques).
  macOS + Codex desktop app: if `codex` is symlinked out of the app bundle,
  its sibling helper `codex-code-mode-host` must be symlinked into the same
  directory too, or every run fails with "failed to spawn code-mode host",
  recreate both symlinks if you hit that. Check where `codex` actually points
  with `ls -l`: as of 2026-07 it resolves to
  `/Applications/ChatGPT.app/Contents/Resources/codex`, not `Codex.app`.
- Always pass `-s read-only` on critique runs, don't rely on the sandbox
  default, which the user's config can change. Only the explicit co-coder
  flow uses `--sandbox workspace-write`, and only in a worktree.
- Run Codex calls via Bash `run_in_background: true`; do other work while
  waiting.
- If Codex is down (auth/install), say so; never present a Claude-only
  plan as dual-plan reviewed.
