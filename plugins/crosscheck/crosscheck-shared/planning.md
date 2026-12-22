# Planning: the steps /dual-plan and /tri-plan share

Both skills follow every step here. "Critic" means each outside model in the
run: Codex in /dual-plan; Codex and Gemini in /tri-plan. **Tri only** marks
what /dual-plan skips. **Aim: agreement within 3 complete rounds.**

## 0. Gate, choices, folder

1. Gate check (gate.md).
2. Preflight on the defaults, then the menu or the stated choices
   (options.md). Gemini turned off or out of quota: this is /dual-plan, and
   every later report says so. Codex missing: wait or stop.
3. Make the run folder (run.md). If the user has a paused directory, check it
   for a run to resume (pausing.md).
4. Record `<repo root>` (`git rev-parse --show-toplevel`) and `<base>`
   (`git -C "<repo root>" rev-parse HEAD`). Documents with no repo: run.md,
   "The run folder".

## 1. Scope the work

Explore the codebase first. Then write `<run folder>/plan.md` in two passes.
First: `# <title> (v1)` as the first line, the repo root and base commit,
`OWNER QUESTIONS`, and the claims table. Round 0 checks those. Only then add
the plan: goal, files to touch, approach, data-shape changes, risks, test
plan.

**One plan per risk level.** If low-risk work (copy, styling, docs) is mixed
with data shape, auth, credentials, queues or deploy, propose a split in
`OWNER QUESTIONS` (default: split). A plan that ships first must be safe to
ship alone.

**Cross-repo impact goes in the plan.** For each queue, message field, event
or API another repo consumes, run whatever cross-repo search the project has.
Record repo, path and direction (consumes or produces), and any repo it could
not search. Never paste the code it matched; egress.md covers other repos'
names.

**The claims table** has one row per API, function, flag, config key or
credential the plan relies on, and one per **behaviour of existing code** it
depends on: which value wins when two sources disagree, what a failed read
does, what a library call returns for the real type, what scope a request
resolves to. Each row says what is assumed and how it was checked. Checks are
read-only: source, docs, `--help` on installed third-party tools, never the
repo's own scripts. What reading cannot settle, or would touch a live service
or data, is `UNVERIFIED`, unless the user approves that exact call. The table
is there to be attacked: Claude's checks share Claude's blind spots.

**`OWNER QUESTIONS`.** If someone other than the user is accountable for
something the plan touches (the production database, the deploy pipeline, the
cloud account), put their questions here, each with the safe default the plan
uses meanwhile, marked `LOAD-BEARING` or not. Give the user the list before
round 0. Round 1 waits for the load-bearing answers unless the user says to
go on with the defaults. That person's sign-off is a gate, not a data point:
they get lens B's checklist, and they catch operational problems a
correctness review does not reach. If they ask for something that contradicts
the brief, plan the safer, more reversible option, define exactly one
behaviour, and take the conflict to whoever owns the brief. No questions:
write "OWNER QUESTIONS: none".

## 1b. Round 0: the claims, Codex only

Freeze attempt 0 (step 2), fill `plan-round0.md`, and launch it as
`a0-claims` with the `PLAN: ` receipt and `--verdict "CLAIMS-CHECKED"`. Fix
each wrong row, add each missing one, then write the approach. It does not
count as a round. If it fails twice, tell the user: go on, with every claim
unchecked until round 1, or stop.

## 2. Critique: two lenses per critic, in parallel

**Freeze the version:**

```bash
bash "<shared dir>/bin/freeze.sh" "<run folder>/plan.md" "<run folder>/plan-v<V>-a<K>.md" "<repo root>" "<base>"
```

(With no repo, leave out the last two.) `FREEZE: STOP` about HEAD: the code
moved, so update the base and re-check the claims it touches. About a dirty
tree: ask the user to commit what the plan builds on; never commit or stash
unasked. Nobody edits the repo during a round. `<K>` goes up at every freeze
and is never reused. Scan the frozen file.

**Build each prompt** as `a<K>-<critic>-<lens>`, critic `codex` or `gemini`,
lens `A` or `B`. Parts, in order:

1. `.head.md`: the preamble (`plan-preamble-codex.md`, or
   `gemini-read-preamble.md` for Gemini), then `plan-lens-a.md` or
   `plan-lens-b.md`, then from round 2 `plan-ledger-appendix.md`, all filled.
   The ID prefixes are `CX-A`, `CX-B`, `GM-A`, `GM-B`.
2. Lens B only: `sr-codex.md` or `sr-gemini.md` (egress.md).
3. `.close.md`: `plan-lens-a-close.md` or `plan-lens-b-close.md`, filled. Nothing comes after it.

**Launch** all passes together (run.md) from `<repo root>`, with
`--receipt-file "<run folder>/plan-v<V>-a<K>.md"` and the prefix `PLAN: ` for
Codex or `READ: ` for Gemini. Gemini also gets
`--read "<run folder>/plan-v<V>-a<K>.md"` and `--limit 25`.

- Lens A asks whether the plan is **right**:
  `--verdict "SOUND|SOUND-PENDING-OWNER|NEEDS-CHANGES"`.
- Lens B asks whether you would **let it run**:
  `--verdict "AUTHORIZE|AUTHORIZE-PENDING-OWNER|DO-NOT-AUTHORIZE"`.

They find different defects, and a plan can pass A while failing B in ways
that damage production. Every lens runs in every round: a fix for one can
open a hole in the other.

After the last pass returns, run
`freeze.sh --check "<run folder>/plan-v<V>-a<K>.md" "<repo root>" "<base>"`
(no repo: without the last two). Anything but `FREEZE: UNCHANGED` voids the round.

## 3. Adjudicate

Merge everything into `<run folder>/ledger.md`: ID, critic, lens, grade, the
point, what was done.

- **Verify every point against the code**, points both critics raised
  included. Accept it and change the plan, or reject it with evidence.
- **The grade is the critic's.** Claude wrote the plan, so Claude may rebut a
  grade in the ledger but not lower it. The critic answers next round.
- **OWNER-DECISION is the critic's label too.** Put each one in this round's
  status: the question, the positions, the plan's default, whether the
  critics call the default safe, and a recommendation. A default a critic
  calls unsafe is an ordinary open BLOCKER.
- **Check the fix.** For each accepted point, re-read every file:line the new
  text relies on, and add claims rows for what it newly assumes. Log each
  change: point ID, what changed, what was re-read. A fix reading cannot
  settle is `FIX-UNVERIFIED`.
- **Standing risks:** the critic makes the match (`standing-risks.md`).
- **Gemini citations:** check each one (gemini.md).
- Weigh agreement by whether the critics shared a question. Agreement across
  different lenses is the strong signal. Silence on a topic means nobody
  asked, never "no problems there".

## 4. Converge

Each round sends the full revised plan, a new frozen copy, with the ledger
and the change log: never only the changes. Those two never tell a critic how
to grade or label a point.

- **Done** when every critic returns SOUND and AUTHORIZE, or their
  `-PENDING-OWNER` forms, on the same version.
- **A complete round** has every pass valid on one frozen copy. A round still
  missing one after its retry counts toward neither the cap nor sign-off.
  Stop and ask: run it again later (pausing.md), or go on as /dual-plan if
  Gemini is the one missing.
- **Cap: 3 complete rounds.** Points still open then go to the user as named
  decisions: who holds what, and a recommendation. Never fake consensus.
- **Going in circles: stop early.** When every open BLOCKER in a round
  repeats a point the ledger already answered, with no new evidence, another
  round will not settle it. Take those points to the user now, as at the cap; this is
  an exception to when you may wait for them (below).
  When the new BLOCKERs are all about parts the goal does not need, offer to
  cut those parts instead of guarding them.
- **A ruling round** is the one exception to the cap. When the user rules
  differently from a default the critics reviewed, the ruling goes into the
  plan and to every critic, both lenses, as one full round. It cancels each
  `-PENDING-OWNER` verdict that rested on the old default. What it leaves
  open goes to the user. A ruling that matches the reviewed default changes
  nothing and needs no round.
- **New points in a later round** carry on from the highest number that prefix
  has used, so an ID always means one point.
- **Any other change after the critics' last look** is `UNREVIEWED` wherever
  the user sees the plan, and the plan is not called signed off. The user may
  buy one more round for it; that round follows the ruling round's rules.
- **Status after every round:** open BLOCKERs and SHOULDs per critic and
  lens, the verdicts, new OWNER-DECISIONs, any missing pass. Wait for the
  user only when every open BLOCKER is theirs to decide.
- NITs never block; they go in an appendix.

## 5. Approval

Run the gate check again. Present the plan with: what the critics changed;
open counts and verdicts per round, incomplete and ruling rounds marked; the
models, the number of passes and the time taken; each open SHOULD with its
risk; each OWNER-DECISION and its ruling; each `UNREVIEWED`,
`FIX-UNVERIFIED` and disputed item.

No code before the user approves, and no approval while an OWNER-DECISION, a
resource owner's gate or a ruling round is open. The plan shown must be the
last frozen version, word for word, or have each later change marked
`UNREVIEWED`. On approval, keep exactly what was approved.
`plan-approved.md` is always the plan now in force: if the user later approves
a changed one, first rename the old file and its `.sha256` to
`plan-superseded-<n>.md`. Approved as last reviewed:

```bash
cp "<run folder>/plan-v<V>-a<K>.md" "<run folder>/plan-approved.md" && cp "<run folder>/plan-v<V>-a<K>.md.sha256" "<run folder>/plan-approved.md.sha256"
```

Approved with later changes:

```bash
bash "<shared dir>/bin/freeze.sh" "<run folder>/plan.md" "<run folder>/plan-approved.md"
```

## 6. Build

Claude writes the code; no critic edits the working tree. If the build will
outlive this session, pause the run (pausing.md): the approved plan goes with
it. If the deliverable runs later (scripts, a runbook, config), say what
stays unverifiable until it exists, and put a bounded dry run of the real
thing before the real run. Run retry, cleanup, timeout and exit-code logic
from a truth table; such bugs have passed several model reviews.

## 7. Close with a review

Before any pull request or merge, run the closing review on the finished
change: the one tiers.md gives it, and never less than /dual-review after
/dual-plan or /tri-review after /tri-plan. It keeps this run's model choices.
Give it the path of `plan-approved.md`, so it adds the plan trace. The pull
request gets a summary of the plan, not the claims table or the critiques.

When the run ends for any reason: clean up (run.md), delete its paused copy,
write the run-log line if there is a log (pausing.md).
