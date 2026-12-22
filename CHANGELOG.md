# Changelog

Plugin versions live in `plugins/crosscheck/.claude-plugin/plugin.json`.
Dates are commit dates. Every entry since 1.2.1 was itself reviewed by
at least one outside model before it shipped; the findings that changed the release are
noted where they mattered.

## 3.2.0 (2026-12-23)

Every model judges from the same facts.

- **`/tri-strategy`:** Codex and Gemini see a list of the data you have, without
  values, and ask for what they need before Claude pulls the evidence. You say yes before
  that list leaves. Requests that could not be met are named in the memo.
- **All commands:** Claude may not use a fact it did not share with the others.
  What you hold back is held back from all of them, and the report says so.
- **`/tri-review`:** Gemini has no search tool, so it only ever saw the changed
  files. It is now handed the files that use what changed, each one scanned for
  keys and passwords first.

## 3.1.0 (2026-12-22)

Better questions, learned from reading similar projects (README, "Thanks").

- **Reviews: a new Codex pass, "reach".** It looks past the changed lines: who
  else uses this, who loses something that worked, whether the code keeps its
  promises, what happens on a retry or a failure, and what it costs. It runs on
  code changes that are not small and low-risk. The small test behind it is in
  `WHY.md`.
- **Review findings** from Claude and the prompted bug passes now name what
  triggers them and say CHECKED or ASSUMED. Unsure findings are labelled, not
  dropped. The built-in Codex review takes no prompt, so it keeps its own form.
- **Text inside a change** that tries to give those reviewers orders is
  reported, not followed.
- **Plans:** critics also imagine the plan was built and failed, and say why. A
  round that only repeats settled points ends the loop early, with the choice
  to cut scope.
- **Decisions and strategy:** in the cross-examination, each model is asked what
  every option leaves out, and the record names the smallest first step that
  would test the choice.
- **Research:** Claude checks that each quoted line is on the saved page before
  the auditors start.
- **Easier to find:** plain descriptions and keywords in the plugin files.
- **New README pictures,** with phone and dark versions. They are drawn by
  `scripts/readme-art/make.py`.

## 3.0.0 (2026-12-22)

Latest models, a choice before each run, and the risky steps moved from
copied command lines into tested scripts. From a `/tri-review` of all seven
skills at 2.17.0.

**Breaking**

- **Claude's seat is Opus 5.6 at effort high** in every skill. Anything else
  stops with instructions, unless you say to go on. A newer Opus or a higher
  effort also passes.
- **Windows needs WSL.** The PowerShell table, which was never tested, is
  gone.
- Plain-copy installs must replace `crosscheck-shared/` as a whole (README,
  "Install").
- `receipt.schema.json` is gone: `leg.sh` checks receipts and verdicts itself.

**Models and choices**

- Codex runs GPT-6.3 Astra at high. The model is now always passed: before,
  it was whatever the CLI defaulted to.
- Gemini runs Gemini 4 Carbon for plans and decisions, Gemini 4 Neon for
  reviews and research. The old seats no longer exist, and the quota fallback
  is gone because all Gemini models share one limit.
- **One question before each run** picks the Codex and Gemini models, with a
  default. Skip it with `defaults`, `fast`, `deep`, `codex=...`,
  `gemini=...`, or a line in your CLAUDE.md. `options.md` is the only file
  that names outside models.
- A free preflight checks logins, models, retirement dates and Gemini quota.

**Fixed: safety**

- The secret scan said CLEAN when its pattern file was missing or empty. It
  now fails closed.
- Branch and file names could run as shell commands inside double quotes.
- Codex reviewers still had connected apps, plugins, hooks, subagents and web
  search. All are off (the built-in review rejects the switch for subagents). The `/tri-research` web auditor has no shell.
- Gemini runs under session-only rules that deny commands, writes, credential
  stores, and every env or key file in reach, listed by exact path because
  `agy` ignores wildcards. It does not start while an MCP server is on unless
  you accept that, and
  the skills no longer switch your servers off and on.
- The skills refuse to run from inside the repo they are reviewing.
- Reviews no longer run the repo's checkout hooks, and a co-coder cannot
  redirect the git commands that collect its work.
- Secret-looking untracked files were read before you were asked.
- A real secret is removed at the source, not only from the patch: the
  built-in Codex review reads the repo itself.
- `/tri-strategy` and `/tri-decide` ask for a yes to the exact figures and
  quotes they send, and again for any found later.

**Fixed: correctness**

- A review of commits runs in a clean checkout, so uncommitted edits no longer
  leak into it.
- The stop check missed Gemini processes and could kill a healthy pass. Each
  pass now records its own process group.
- Two paused runs with the same name overwrote, then deleted, each other.
- The co-coder hand-over left out new and staged files.
- The unfilled-template check refused diffs that contained that text.
- Every reply to a prompted review, plan, audit or case must end with a verdict, so one cut off halfway is caught.
- `/tri-research`: Gemini cannot open web pages, so it audits saved copies and
  searches for contradictions, and the report says so. "The minority wins if
  its words are on the page" now also needs the words to match the claim's
  exact terms.
- `/tri-decide` and `/tri-strategy` classify with a first-match list, work
  with two proposers, and no longer commit their own records.
- Skill descriptions are quoted: a strict YAML parser rejected them.

**Simpler**

- `/dual-review` and `/tri-review` share one procedure (`reviewing.md`), the
  plan skills another (`planning.md`). The near-copies had drifted.
- `scripts/test-tools.sh` tests the scripts against stand-in CLIs, in CI.
- The README is short, with a picture. The detail moved to `docs/`.

This version went through `/tri-review` twice, then a Codex pass on the fixes.
The changes after that pass are covered by the script tests only.

## 2.17.0 (2026-12-09)

Working rules for every run, in `crosscheck-shared/run.md`: briefs to
Claude subagents state the goal, why and a done-when test instead of a step
script; evidence already recorded for the same pinned commit is cited, not
re-run; after a dual-review or tri-review fix round, one confirming pass on
a newly pinned snapshot instead of a fresh full run (full again for auth,
billing, production data or rollout; plan skills keep every-lens review of
every revision); small work stays in the main loop; every subagent return ends with an
"Issues:" line, placed above any closing waiver block. Blind legs, pinning, the gate and approvals are unchanged.
Reviewed with one Codex pass (2 BLOCKER, 1 SHOULD, all fixed) and one
confirming pass under the new rule.

## 2.16.0 (2026-11-27)

Shared plumbing, one set of prompt templates, and the fixes from a
whole-set review and its dual review.

- **`plugins/crosscheck/crosscheck-shared/`** holds what every skill repeated:
  `gate.md` (the Claude, Codex and Gemini seats and the session check),
  `run.md` (run folder, literal paths, background legs and the 30-minute
  stop by this run's own process, pinning, secret scan, cleanup, paused
  runs, the run log, one PowerShell table), `codex.md`, `gemini.md`,
  `egress.md` (what may leave the machine; which standing-risks lists
  count), `tiers.md` (which gate fits which change), `WHY.md`,
  `secret-patterns.txt` and `prompts/` (templates Claude fills; a launch
  is refused while any `<FILL:` remains). Each skill's mandatory first step
  reads them at `<its base directory>/../../crosscheck-shared/`. **Plain-copy installs
  must copy `crosscheck-shared/` too** (README, Install).
- Dual and tri skills keep their own steps; where two siblings still
  differ, the stricter rule wins and the difference is reported. The old
  "the tri rule is current" line is gone.
- **Secret scan** of every outgoing file before any leg starts, printing
  only file, line and pattern number, never the value.
- **Receipts required** from every Gemini pass (a citation is no longer a
  substitute); rebuttals open with a `REBUTTAL:` receipt and every
  finding is answered under its own quoted file:line; a rebuttal is a
  full pass with an output file, a log, the 30-minute stop and one retry.
- **Codex probe** once per run, reading the startup `model:` line.
- **Plan skills:** one definition of a ruling round (a full-plan round,
  the single exception to the 3-round cap, never reopening closed points;
  no approval with a ruling the critics have not seen); deterministic
  output names; the closing review gets the approved plan and runs a
  plan-trace pass; the co-coder run has its own validity rule.
- **Review skills:** every external pass launches together in step 3;
  every repo-bound external launch (codex, agy, the patch command) starts
  with `cd` to the repo, step-0 git calls run directly or with `git -C`, and
  no-repo legs run from the run folder; the blind
  Claude leg is written by the main loop or pinned subagents, with
  `/code-review` only as an extra finder; the project's narrow checks run
  on the Claude leg under the existing guard; a ready-to-paste
  waived-findings block; standing-risks blocks reach rebuttals too.
- **Decision skills:** a run folder, output files, validity, receipts,
  timeouts and cleanup like the others; the credential-store ban in every
  prompt; premise verification before the brief; "medium stakes" defined;
  /tri-research re-fetches every row an auditor did not confirm (a
  `CORRECTED` value is adopted only after Claude reads it on the page),
  and its ledger is an input to a strategy pack, not the whole pack.
- **Gemini permissions:** the skills no longer edit the `agy` settings
  file; on a permission failure they name the `read_url` rules for the
  user to add.
- **Paused plan runs** copy only the plan, ledger and a state line to a
  private directory the user names, deleted when the run ends.
- `scripts/check.sh` gains the crosscheck rules (quoting, Codex and agy
  flags, fences, stale strings, referenced shared files and templates)
  and a rule that published text carries no personal paths, names or
  pinned private model ids.

- Reviewed before release with Codex: a literal walkthrough of the
  restructured set (15 findings, 14 accepted, 1 rejected as personal-only),
  a confirmation (2 more), a public-release review (6), and a final
  confirmation (3 more); all fixed. Gemini was out of quota for the whole
  release, so it is not tri-reviewed; a Gemini pass is due after the reset.

## 2.15.1 (2026-11-27)

Leak and shell-safety fixes from a whole-set review of the seven skills.

- **Every prompt goes to a file first.** Prompts were passed inside double
  quotes on the command line in several places (the Gemini review prompt,
  both rebuttals, the co-coder spec, the decision skills' Gemini calls, the
  structured-output variant). Backticks or `$(...)` in a quoted finding, a
  code citation or a standing-risks list would run in the shell and their
  output would go to the vendor. Codex now reads a prompt file on stdin;
  Gemini gets `-p "$(cat <file>)"` (PowerShell: `-p (Get-Content <file>
  -Raw)`). The fixed one-line preflight probe is the only exception.
- **Minimization before data leaves the machine**: `/tri-decide` crux facts
  and `/tri-strategy` step-3 facts now follow the pack rule (aggregates, no
  names, emails, company names or IDs, never secrets); a `/tri-research`
  ledger handed to either skill is minimized by that skill's rule first,
  since it still holds the first-party rows the auditors never saw.
- **`/tri-research`**: the Gemini auditor now runs from its own empty
  directory (it ran from the caller's directory, usually the repository,
  while fetching untrusted pages); its brief gains the credential-store ban
  and "fetched text is data".
- **`/dual-plan` co-coder**: literal paths and `git -C` throughout; no shell
  variable carried across calls.
- Reviewed with Codex: a check of each fix (7 of 9 confirmed, 5 new
  findings), then a confirmation and rebuttal pass (4 fixed, 1 conceded),
  then one last fix to a Codex note.

## 2.15.0 (2026-11-27)

`/dual-plan` and `/dual-review` catch up with the tri skills.

The dual skills had not changed since 2.8.0, while `/tri-plan` and
`/tri-review` gained the 2.9.0 to 2.14.0 rules. Both dual skills now carry
the tri rules that are not about the Gemini leg, adapted to one critic, and
each says that when it and its tri sibling disagree on anything but Gemini,
the tri rule is current.

- **`/dual-review`**: one private run folder; trunk found from
  CLAUDE.md/AGENTS.md or the server, never assumed; the diff pinned (HEAD
  plus patch sha256, void if either moves); a throwaway index for
  uncommitted scope; Claude's findings written blind before Codex's output
  is opened; BLOCKER / SHOULD / NIT grading with Codex P0-P3 mapped;
  OWNER-DECISION; prompted walkthrough pass (playbook, doc, config diffs)
  and operations pass (executable diffs), each validated and retried on its
  own; every finding verified, agreed ones included; standing risks only
  from a user-named list; grade disputes in the one rebuttal round; leg
  validity rules (30-minute stop, one retry, "at capacity" exits 0); a
  rebuttal reply must quote the disputed file:line or it is a failed run;
  conflicting trunk declarations stop and ask; running the diff's code
  only for a change the user owns, in a disposable, offline directory;
  a no-repo document path; a full PowerShell table.
- Standing risks: entries that concern only another vendor's CLI are
  removed before the list goes to Codex, not merely marked as not
  applying.
- **`/dual-plan`**: the 2.12.0 round machinery: claims table with
  behaviour rows and a Codex-only round 0; `OWNER QUESTIONS` with
  LOAD-BEARING marks; one plan per risk level; two lenses as separate
  passes per round on a read-only snapshot with a nonce the critic must
  echo; HEAD equals BASE and a clean tree before every round; complete
  rounds only count; OWNER-DECISION and `-PENDING-OWNER` verdicts, revoked
  by a ruling that differs from the reviewed default; check-the-fix change
  log; `UNREVIEWED` and `FIX-UNVERIFIED` labels; status after every round;
  the resource-owner and execute-the-artifact sections. A ruling that
  differs from a reviewed default always gets a review round, past the cap
  too. Cross-repo repo names and paths go to the vendor only with the
  user's say-so, else as neutral labels. The co-coder worktree lives in
  the run folder and is removed at the end of every run. PowerShell forms
  for the nonce and cleanup.
- Reviewed before release with Codex: an "execute literally plus port
  gaps" pass on the source versions (16 findings, all accepted), a
  confirmation pass (4 more, accepted), and a pass on this public text
  (9 more, accepted), then a final confirmation.

## 2.14.0 (2026-11-08)

Gemini quota exhaustion no longer stalls a run.

- **Gemini preflight** in `/tri-review` (and referenced by `/tri-plan`,
  `/tri-decide`, `/tri-research`, `/tri-strategy`): a one-line probe of the
  chosen model before any pass. On `RESOURCE_EXHAUSTED` the run moves, for
  its whole length and without asking, to the newest previous-generation
  Gemini at high effort, labelled `quota fallback` with the reset time.
  Previously the fallback needed the user's permission, so a run either
  stopped or burnt a pass and its one retry on the 429 first.
- **Fall back a generation, not an effort tier.** Verified 2026-11-08: the
  three Argon tiers reported one reset clock, so they share a quota.
- Users who want the old ask-first behaviour say so; the skills then stop
  and ask, as before. A fallback that is also exhausted always stops.
- The probe runs only once a run is known to need Gemini (after a non-empty
  patch, after any `agy mcp` disable step), in the run folder, with a
  PowerShell form. Every launch command takes the chosen `<gemini-seat>`.
- The fallback gets the identical input every other leg gets.
- Reviewed before release with Codex (5 findings) and Gemini on the
  fallback seat (6 findings), then a Codex confirmation pass (2 more:
  per-pass model labels in a mixed round, the schema command's seat) and a
  last one (quote the probe's run-folder path); all 14 accepted.

## 2.13.0 (2026-11-03)

`/tri-review` gets the parts of the 2.12.0 `/tri-plan` rewrite that fit a
one-pass review.

- **One private run folder** (checked to be outside every git work tree)
  holds the patch, prompts and outputs, and is removed by its literal path
  at the end. Commands use literal paths, since shell variables do not
  survive between agent Bash calls.
- **Pin what is reviewed.** HEAD and the patch's sha256 are recorded before
  the legs start and checked after they return and again before the
  report; a change voids the review.
- **Valid legs only.** Codex must exit 0 with a real review and no fatal
  diagnostic; Gemini's receipt must match the patch; every prompted pass
  ends with a verdict line (4a: `CLEAN` / `FINDINGS`). A leg stuck for 30
  minutes is stopped. A failed leg gets one retry; one still missing makes
  the report a `/dual-review`, two make it Claude-only.
- **OWNER-DECISION.** Prompted passes may mark a finding only the user can
  settle. Confirmed ones go to the user as decisions; rejected ones go
  through the rebuttal.
- **Rebuttals never instruct the leg what to conclude.** A grade dispute may
  state Claude's proposed grade as evidence and asks for the leg's final
  grade.
- Reviewed by Codex and Gemini 3.8 Flash before release (two rounds). The
  first round found the cleanup command relying on an unset variable, Codex
  commands without the output file the validity rule checks, a pass with no
  verdict line, and OWNER-DECISION rules that contradicted each other; all
  fixed.

## 2.12.0 (2026-11-03)

`/tri-plan` is rewritten to converge in fewer rounds. A plan that took 12
rounds showed where they went: wrong readings of existing behaviour that the
claims table never listed, decisions only the user could make argued
between models, fixes that broke something else, and rounds where one
critic never returned both lenses.

- **Round 0, claims first.** Codex alone checks the claims table before the
  approach is written. The table now also lists behaviours of existing code
  the approach depends on: precedence between sources, failure and default
  behaviour, return types, scope resolution.
- **Owner questions up front.** Questions only a resource owner can answer
  go out before round 1, each with a safe default, marked LOAD-BEARING or
  not. Critics can mark a point `OWNER-DECISION` and return
  `SOUND-PENDING-OWNER` / `AUTHORIZE-PENDING-OWNER` when its default is
  safe; a ruling that differs from that default sends the plan round again.
  Prompts may no longer tell a critic how to label or grade a point.
- **Check the fix.** Every accepted fix is re-read against the code, logged
  in a change log the critics review, and marked `FIX-UNVERIFIED` when
  reading cannot settle it.
- **Complete rounds only.** Four valid passes on one frozen snapshot (a
  read-only copy with a one-off nonce the critic must quote), with HEAD
  equal to the plan's base and a clean tree. A failed pass gets one retry;
  a round still missing a pass does not count, and the choice is a new round
  later or /dual-plan. Stuck passes stop at 30 minutes. A status goes to the
  user after every round.
- **One plan per risk level**, a private run folder outside every repo
  (checked), document-review mode, PowerShell rows for the new commands,
  and a 25-minute Gemini timeout.
- Reviewed with `/tri-plan` itself over four rounds plus two confirmation
  passes (Codex and Gemini 3.8 Flash; Gemini 4 Argon was out of quota). The
  release's own review of the public text found an unset `$OUT` in both
  command examples, a verdict-last-line rule the prompt order contradicted,
  snapshot names that collided after a failed round, and a dirty-tree rule
  that committed work unasked; all fixed before release.

## 2.11.1 (2026-10-19)

- Gemini example refreshed to `gemini-4-argon-high`, the first Gemini 4
  model on the plan (`agy models`, 2026-10-19). 3.6 Flash and 3.1 Pro are
  no longer offered there. Still a floor, not a pin: pick the newest model
  your plan lists.
- `/tri-decide` no longer says to pick a "flash-high tier", and the
  `/tri-review` note about which Gemini lines exist is current. Both found
  by this release's own review (Codex prompted pass and the Gemini 4 Argon
  leg agreed on the first; Argon alone found the second).

## 2.11.0 (2026-10-02)

- **Standing-risks starter list**:
  `plugins/crosscheck/skills/tri-review/standing-risks.example.md`,
  seven toolchain-wide risks (reads not sandboxed, prompt-only rules,
  vendor egress, Gemini conversation retention, no process supervision,
  the global `agy` allowlist, the run log), each with concrete "made worse
  if" triggers so the yes / no in a review is a check, not a judgement.
  Copy it out of the plugin directory (updates replace it) and name its
  path in CLAUDE.md or AGENTS.md; the skills use a list only when named.
- **`/tri-plan` applies the same rule to Lens B**, which raises these
  concerns most: a matching point is reported by reference, and only "made
  worse by this plan" keeps it a BLOCKER.
- README tip on keeping the list.
- From this release's own /tri-review (blind Claude leg, Codex built-in
  review, graded Gemini pass, walkthrough pass; 17 raw findings, 2 partly
  or wholly rejected and conceded): `/tri-plan` gave the list only to
  Claude, so a critic could never sign off on a risk no plan revision can
  resolve (Codex and Gemini both caught it); the list now goes to the
  critics and to every prompted /tri-review pass, the leg makes the match,
  and a match Claude proposes goes through the grade rebuttal. A list
  named in repo files must stay under the repo root, and a diff cannot
  change the list it is judged by. SR-1, SR-2 and SR-5 also count NEW
  unguarded additions as "made worse", not just removals; vague triggers
  made decidable. The walkthrough leg's first try failed with "Selected
  model is at capacity" while exiting 0: now documented.

## 2.10.0 (2026-10-02)

`/tri-review`, from this week's five review runs. The proposal behind this
release was itself tri-reviewed, and lost its headline: replacing Codex's
built-in review on playbook diffs. All three legs showed the built-in review
had found real defects on playbook diffs; its one low count came from a
different question. It stays on every diff, and the new pass is added.

- **Trunk detection.** CLAUDE.md or AGENTS.md first; otherwise
  `git ls-remote --symref origin HEAD` (the server, not the cached
  `origin/HEAD`, which can be years stale), validated with
  `git rev-parse --verify`; stop if they disagree. The trunk is named in
  the report.
- **Prompted Codex pass for playbooks, prompts, plans, docs and config**,
  alongside the built-in review: walk each changed section as an agent
  executing it literally. Findings on lines the change neither touches nor
  exercises are reported as PRE-EXISTING and never block. A whole-repo
  walkthrough is a separate periodic audit (new README tip).
- **Blind Claude leg.** Claude writes its findings to disk before opening
  either external output, on the same baseline question as the others, so
  the agreement tags mean something.
- **Graded findings.** BLOCKER means a failure caused or exposed by this
  change; Codex's P0-P3 map onto the grades; a toolchain-wide concern is at
  most SHOULD; severity belongs to the leg that raised it. Open BLOCKERs
  mean the review recommends against merging; the user decides.
- **Every finding is verified, agreed ones included**, against what was
  reviewed (HEAD, or the patch for uncommitted work), never the base
  commit, where new lines do not exist.
- **Standing risks** the user keeps are matched by reference, with "made
  worse by this change: yes / no"; yes is a BLOCKER again, and Claude never
  adds to the list.
- Optional run log of counts only; misses are logged when they surface.
- From this release's own /tri-review, run under the new rules (blind
  Claude leg, built-in review, graded Gemini pass, the new walkthrough pass,
  the operations pass; 30 raw findings, none rejected, 3 systemic waived):
  the trunk is fetched before it is validated, and the server is asked only
  when CLAUDE.md/AGENTS.md are silent (all four external passes caught the
  order); grade disputes get their own rebuttal outcome that keeps the
  finding, and differing grades file under the highest; external output
  goes to files so the Claude leg stays blind; the walkthrough and
  operations prompts grade, and AUTHORIZE means no BLOCKER; trunk names and
  cited paths are treated as data; standing risks apply only to a list the
  user named. The walkthrough pass produced the most useful findings of
  the four on its first run.

## 2.9.0 (2026-10-02)

`/tri-plan` convergence, from its own run history: every recorded run used
all three rounds, and two ended with changes no critic ever saw (one with
ten amendments made after the cap). The proposal behind this release was
itself tri-reviewed; two of its ideas (change-only rounds, dropping a lens
early) were cut because they would have weakened the final-plan guarantee.

- **Claims table.** The plan records its base commit and ends with every
  API, flag, config key and credential path it relies on, and how each was
  checked. Checks are read-only; anything needing a live call or a
  credential is `UNVERIFIED`. Lens A re-checks every row rather than
  trusting it, and names claims the table is missing.
- **Numbered, graded points.** Critics number each point and grade it
  BLOCKER / SHOULD / NIT with typed evidence (file:line, command output,
  config fact, or "needs an operator fact"). SOUND and AUTHORIZE mean no
  open BLOCKER. Severity is the critic's: the plan's author can rebut, not
  downgrade. Open SHOULDs reach the user with their risk; NITs never block.
- **Full plan every round, every lens every round**, with changes marked
  and the points ledger attached; each critic answers its open points
  before raising new ones.
- **No unreviewed changes.** Anything changed after a critic's last look,
  including post-cap amendments, is shown as `UNREVIEWED`, and the plan is
  never called signed off while any exists.
- **Gemini citations are re-checked** against the base commit
  (`git show <base>:<path>`); it has cited stale checkouts even when run
  from inside the right worktree.
- The approval summary gains a per-round table of open points per critic
  and lens. An optional, redacted run log records hits and misses
  (`MISSED-BY-ALL`), so the cost of each critic and lens can be measured.
- From this release's own /tri-review (Claude, Codex review + operations
  pass, Gemini; 18 findings, 2 rejected and conceded on rebuttal):
  critics are now told how to answer the ledger from round 2 (without it
  they re-review from scratch); "never present an unseen plan" and the
  `UNREVIEWED` label no longer contradict each other; Lens A, which now
  re-checks credential rows, gets the same credential-store ban as Lens B,
  and the table names credentials by identifier only; `--help` probes are
  limited to installed third-party CLIs; Gemini citations are re-checked
  quoted, and against the working tree when the plan builds on uncommitted
  changes; scratch files are deleted on any exit; the PR gets a plan
  summary, not the claims table; the run log is only written to a file the
  user has named.

## 2.8.0 (2026-09-27)

Second audit pass: Codex and Gemini each walked every skill as an agent
executing it literally (81 raw findings, deduplicated, each checked against
the text; one rejected by test: `git worktree add` into a fresh `mktemp -d`
directory works).

- **`/tri-decide` and `/tri-strategy` now send Codex its instructions.**
  Both piped the bare brief or evidence pack to `codex exec -`, which takes
  stdin as its whole prompt, so the ask, the lens, and the MISSING FACT rule
  never arrived. Same bug class `/tri-research` fixed in 2.4.0.
- **Cross-examination carries each leg's own earlier answer.** Every CLI
  call is a fresh session, so "what do these account for that yours did
  not?" referred to nothing.
- **`/tri-research` splits the ledger before auditing.** Step 3 sent the
  whole ledger to web-enabled auditors while its Notes forbade first-party
  rows there. Scratch paths are now real (`$WORK`), outside the repo; the
  Gemini leg's MCP servers are disabled for the audit.
- **`/tri-review` never touches the real index.** Untracked files are
  marked in a throwaway index copy (`GIT_INDEX_FILE`), replacing 2.7.0's
  add/reset pair, so an interrupted run cannot leave staging changed. It
  stops on an empty patch and on untracked secret-looking files.
- **The operations pass says who runs it and how**: plain `codex exec` with
  the patch inlined (`review` cannot take a custom prompt with a scope).
- **Reviews no longer grant shell network**; running a diff's code for the
  state-machine check happens only in a disposable, credential-free place.
- `/tri-plan`: the round cap covers DO-NOT-AUTHORIZE too; a human
  reviewer's conflicting requirement revises the plan and waits for
  approval instead of being implemented; Lens B may read the plan file.
- `/dual-plan` co-coder commits to the branch the feature started on and
  removes its worktree.
- Every skill deletes its scratch files, says where sibling skills live
  under a plugin install, and has a fallback if `/code-review` is absent;
  the receipt schema path is the skill's base directory, not `/path/to/`.
- `/tri-strategy` minimizes the evidence pack before it leaves the machine
  and no longer claims `/tri-research` checks first-party numbers.
- From this release's own review (Codex + Gemini, all 4 accepted): the
  operations-pass command now creates its prompt files (both legs caught
  it); the temp-index `git add` has no pathspec, so running from a
  subdirectory still catches untracked files repo-wide; the ledger receipt
  quotes the first retained public row; MCP servers are restored to their
  prior state, not all enabled.

## 2.7.0 (2026-09-27)

- **Every `codex exec` closes stdin (`< /dev/null`).** `codex exec` waits
  for stdin to reach EOF even when the prompt is an argument, and even for
  `review`, so a background shell with an open stdin hung forever at 0%
  CPU (measured on codex-cli 0.146: 51 s with a pipe held open for 45 s,
  5 s with `< /dev/null`). Fixed in `/dual-review` and `/tri-review` (review
  and rebuttal) and the `/dual-plan` co-coder, which also gains the
  config-isolation flags. Review legs write the final review with `-o`.
- **Model gate is decidable again.** "At least as new as Fable 5.1" could
  not rank Opus 5.5. The gate now passes the newest release available of
  a top-tier family (2026-09: Fable 5.1 or Opus 5.5) and stops on fast
  tiers or on a release whose family has a newer one available.
- **`/tri-review` no longer unstages your work.** The uncommitted-scope
  step marked every untracked file intent-to-add and then said to undo
  with a bare `git reset`, which unstaged everything. It now adds and
  resets exactly the untracked files, guarded against an empty list (an
  empty `--pathspec-from-file` also resets the whole index; verified on
  git 2.54). The patch is written inside the same block, before the
  reset; the first draft reset first and would have dropped the files
  (caught by this release's own review).
- **Critics are told to stay out of credential stores.** `/tri-plan` Lens B
  said "you may read any file needed", and in a real run a Gemini critic
  opened `~/.claude.json`. Lens B and `/tri-review`'s operations pass now
  scope reads to the repository and name credential paths as off-limits.
- **`/tri-research` Gemini auditor setup.** Headless `agy` denies
  `read_url_content` unless the domain is allowlisted, which killed the
  leg; the skill now says to add per-domain `read_url(...)` rules and never
  to allowlist `curl` instead.
- **Nothing is left behind.** Temp files (patch, untracked list, Codex
  output) are deleted after success or failure; `/tri-research`'s Gemini
  URL grants are restored from a copy after the audit, and `/tri-strategy`
  re-enables any `agy` MCP server it disabled (`agy mcp disable` persists).
- `/tri-review` notes: `codex exec review` accepts a custom prompt only
  without `--base`/`--uncommitted`, and silently ignores `--output-schema`
  (both verified).
- `/tri-strategy` no longer claims the trigger "decide this with all
  three", which collided with `/tri-decide`.
- README: a "What leaves your machine" section, the stdin and Gemini
  allowlist tips, about 35 sentences the em-dash pass left garbled, and a
  duplicated paragraph removed.
- `scripts/check.sh` + a GitHub Action: valid JSON, skill names match
  their directories and appear in the README and manifests, the version
  matches the CHANGELOG, no em-dashes, no `codex exec` with an open stdin,
  no unguarded `git reset --pathspec-from-file`.

## 2.6.1 (2026-09-03)

- Style only: every em-dash in the README and the seven skills recast
  (headings take a colon, prompt output formats use `|`, the rest commas).
  No command, flag, or rule changed; the receipt contract in the Gemini
  prompt now reads `INSPECTED: <n> | <first header>` and findings as
  `file:line | issue | why`.

## 2.6.0 (2026-09-03)

- **Model gates on every skill, decidable and floor-based.** `/dual-plan`
  and `/dual-review` gain the same "Model per leg" gate the `tri-*` skills
  carry. The dated model example is explicitly a floor (a newer top tier
  passes; a `[1m]` context-window suffix is the same model), and the
  stop-cases are ones an agent can evaluate from its own environment.
- **Read receipts are machine-checkable.** `/tri-review` ships
  `receipt.schema.json`; `agy --output-format json --json-schema` returns a
  validated `structured_output` (verified on Gemini 3.8 Flash). The
  `--json-schema` flag is rejected without `--output-format json`, which the
  previous note omitted.
- Gemini example refreshed to `gemini-3.8-flash-high`, the 3.7 example went
  stale within a month, so it is now labelled a floor, like the Claude one.
- `/tri-plan` says which form of the plan each critic gets: Codex reads
  stdin as its whole prompt, so the plan must be inlined; Gemini gets the
  absolute path to `read_file`.
- `/tri-strategy`'s "the other models cannot see your business" paragraph
  now reflects that the Codex leg is config-isolated by construction, and
  that the Gemini side needs `agy mcp list` checked (it has no isolation
  flag).
- `/tri-research`'s Codex auditor command gains `--skip-git-repo-check`:
  `-C` into a non-git scratch directory otherwise trips the
  trusted-directory check and the leg dies before any model call (a hang,
  with piped stdin). Caught by this release's own tri-review.
- Prose that still said the Codex leg is "pinned by `config.toml`" corrected
  everywhere: under config isolation the CLI default runs unless
  `-c model=` is passed.
- README: a ten-second setup check, tips for config isolation and read
  receipts, and this changelog.

## 2.5.0 (2026-09-02)

- **Claude leg: "the newest top-tier Claude available", never a pinned tier
  name** (Fable 5.1 as of 2026-09). The Opus pin from 1.4.0 had itself gone
  stale, the failure the rule now guards against.
- **Codex legs run config-isolated**: `--ephemeral --ignore-user-config
  -s read-only` in the canonical command of all seven skills. `-s read-only`
  sandboxes the shell, not MCP; a credentialed MCP fleet in `config.toml`
  otherwise boots against untrusted input. Its own tri-review caught that a
  note-level "prefer" no agent executes is not a fix, all three legs
  converged on it.
- **Hollow-verdict detection**: `/tri-review`'s Gemini prompt demands an
  `INSPECTED` preamble; sibling `agy` legs and the rebuttal round get a
  `READ` receipt. Reproduced failure: a fluent "CLEAN" from a run that never
  opened the patch.
- `/dual-plan` drops fixed `/tmp` paths for `mktemp`; Windows worktree note
  gets a real directory-creation command.

## 2.4.0 (2026-08-23)

- **`/tri-research`**: one researcher, two auditors, one claim ledger. Every
  row carries a status (`CONFIRMED-BY-N`, `CORRECTED`, `DISPUTED`,
  `UNVERIFIED`, `UNSOURCED`, `SINGLE-SOURCE`). Disputes are settled by
  re-reading the source, never by vote, on the live test, two legs agreed
  on a price for different billing terms.
- Codex web search: `-c tools.web_search=true` (`codex exec --search` does
  not exist). `-s read-only` is a write boundary, not a confidentiality
  boundary, first-party rows never go to a web-enabled auditor.
- README restructured: which-skill table, worked examples, when *not* to
  use these.

## 2.3.1 (2026-08-16)

- Gemini model example refreshed to 3.7 Flash.

## 2.3.0 (2026-08-01)

- **Authorization lens** in `/tri-plan` and `/tri-review`: "would you let
  this run unattended against production?" as a separate pass from "is it
  correct?". Reviewers who share one prompt share its blind spots.

## 2.2.0 (2026-07-26)

- **`/tri-strategy`**: three assigned lenses (unit economics, competitive
  positioning, execution capacity) over one evidence pack; no invented
  numbers.

## 2.1.0 (2026-07-26)

- **`/tri-decide`**: blind proposals, anonymized cross-examination, a
  decision record with a revisit trigger. Agreement is not signal here.

## 2.0.0 (2026-07-25, breaking)

- Identifiers renamed: marketplace `model-crosscheck`, plugin `crosscheck`,
  namespace `/crosscheck:*`. Ships `renames` so pre-rename installs keep
  working; see the README migration section.

## 1.6.0 (2026-07-25)

- Repository renamed from `dual-ai-skills` to `model-crosscheck`; install
  identifiers unchanged in this release.

## 1.5.0 (2026-07-25)

- Windows/PowerShell support in all four skills: `<` is reserved in
  PowerShell, `mktemp` → `New-TemporaryFile`, `CODEX_HOME` is a directory.

## 1.4.0 (2026-07-25)

- Claude leg pinned to Opus in `/tri-plan` and `/tri-review` (superseded by
  2.5.0's floor rule).

## 1.3.0 (2026-07-23)

- **`/tri-plan`**: Codex and Gemini critique the plan in parallel; both must
  sign off SOUND, shared 3-round cap.

## 1.2.1 (2026-07-23)

- Fixes from `/tri-review`'s review of itself: `--base origin/<trunk>`,
  sandbox flags mandatory, `mktemp` patch path, "newest Gemini" (not a
  Claude or GPT-OSS entry from `agy models`).

## 1.2.0 (2026-07-22)

- **`/tri-review`**: Claude + Codex + Gemini on the same diff.

## 1.0.0 (2026-07-17)

- `/dual-plan` and `/dual-review`, published as `dual-ai-skills`.
