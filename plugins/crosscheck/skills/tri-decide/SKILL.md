---
name: tri-decide
description: Decide an architecture or technology question with Claude, OpenAI Codex, and Google Gemini proposing independently and blind, then cross-examining each other's approaches. Produces a decision record: options, cruxes, what each bets on, a recommendation, and a revisit trigger, not a winner. Use when the user says "tri decide", "triple decide", "decide with all three", or faces a hard-to-reverse technical decision (datastore, framework, protocol, architecture, build-vs-buy).
---

# Tri decide (Claude + Codex + Gemini)

Three models propose an approach to the same problem **blind**, then
cross-examine each other's proposals anonymized. The output is a decision
record for the user to rule on, never a verdict this skill issues itself.

> **Sibling skills.** `/dual-review`, `/tri-review` and the rest name the
> other skills in this set. Installed as the plugin, invoke them as
> `/crosscheck:<name>`; as plain copies, as `/<name>`. Either way their
> files sit next to this one, so "see /tri-review's Notes" means
> `../tri-review/SKILL.md` relative to this skill's base directory.

## The rule that makes this different from /tri-review

**Agreement is NOT signal here.** In /tri-review, two models flagging the
same line is strong evidence: the claim is checkable against the code. A
design question has no ground truth, and these models share a training
corpus: three of them saying "use Postgres and Redis" is one piece of
conventional wisdom sampled three times, not three confirmations. Invert
the instinct:

- **Converge** → ask "what are all three of us missing?" explicitly. Fast
  unanimity on a hard question means the question was under-specified or
  everyone reached for the same default.
- **Diverge** → that is the product. Something is genuinely
  underdetermined, and that is where the user's judgment is needed.

Never score the options numerically: manufactured precision, and it
collides with the no-percentage-framing rule.

## Before step 0: read the shared files

Claude Code loads only this SKILL.md. Resolve `<shared dir>`: the absolute
path of `<this skill's base directory>/../../crosscheck-shared` (Claude Code states a
skill's base directory when it loads it). Write that absolute path in every
command: commands run from the target repo, where a relative path would
resolve against the repo. If the folder is missing, stop and say the
install is incomplete (README, "Install").

Before step 0 (and before step 1), Read each of these files in full;
their rules are part of this skill:

- `<this skill's base directory>/../../crosscheck-shared/gate.md`
- `<this skill's base directory>/../../crosscheck-shared/run.md`
- `<this skill's base directory>/../../crosscheck-shared/codex.md`
- `<this skill's base directory>/../../crosscheck-shared/gemini.md`
- `<this skill's base directory>/../../crosscheck-shared/egress.md`

Prompt templates, in `<shared dir>/prompts/`
(filled per egress.md, "Prompt templates"): `probe.md`,
`gemini-read-preamble.md`, `decide-propose.md`, `decide-crossexam.md`.

**Legs.** Claude: a proposal, the cruxes, the record (the weakest link
caps the run, hence the gate). Codex and Gemini: one blind proposal each,
then one cross-examination. Both read the repo to ground their claims,
sandboxed read-only.

## Step 0: the gate, then the "don't use me" gate

Run the gate check (gate.md). Then classify the decision against the
three-gates bar (verified premise, scope, reversible) and say the class
out loud:

- **Reversible and cheap** (two-way door, swap in a day, no migration, no
  external contract): **say so and stop.** Recommend picking and moving.
- **Hard to reverse** (data shape, queue or message contract, public API
  shape, vendor lock-in, anything other repos build on, anything with a
  migration cost): proceed. Message and queue shapes are often the sharpest
  one-way doors: a payload change lands in every consumer, and nothing in
  one repo shows them.
- **Medium stakes** (reversible within a sprint, but touching revenue,
  a data shape, or more than one repo): proceed, and step 4 may be
  skipped (Notes).
- **Premise unverified** (it rests on an unchecked claim about what a
  platform API, vendor or subsystem can do): step 0b first.

## Step 0b: verify the premise, before any brief or vendor call

Check the unchecked claim with the tools Claude has: WebFetch the vendor's
own docs (never a model's memory of API capability), read the code (`rg`,
`ast-grep`), query real data shapes (a database tool, read-only). In-app ≠ API.
Then re-classify; half of these dissolve. Nothing has gone to a vendor
yet.

## Step 1: freeze the brief

Create the run folder (run.md, skill name `tri-decide`) and record
`<repo root>`. Write ONE brief, `<run folder>/brief.md`, the **identical
file for all three legs** (different briefs manufacture divergence). Its
first line is `# <title> (brief, nonce <8 hex characters>)`, the nonce
from `openssl rand -hex 4`, so Gemini's READ receipt proves the read. It
holds: the decision as a scoped question; hard constraints (stack, team,
timeline, non-negotiables, what was tried and why it failed); code and
context pointers, so proposals are grounded in this repo; and what "this
worked" looks like in 6 months. A brief without constraints yields three
blog-post answers; most of this skill's value is created here.

The brief obeys egress.md: other private repos by neutral label unless
the user has said otherwise, aggregates not customer rows, no secrets.
Record its sha256 and secret-scan it (run.md).

## Step 2: blind proposals, in parallel

Build both prompt files:

```bash
cd "<run folder>" && umask 077 && cat "<shared dir>/prompts/decide-propose.md" brief.md > codex.prompt.md
```

For Gemini, fill `gemini-read-preamble.md` with the brief's absolute path
into `gemini.head.md`, then:

```bash
cd "<run folder>" && umask 077 && cat gemini.head.md "<shared dir>/prompts/decide-propose.md" > gemini.prompt.md && { grep -c '<FILL:' gemini.prompt.md || true; }
```

Run the Codex probe (codex.md) and the Gemini preflight (gemini.md), then
launch both legs in the background FIRST, each as a Bash call with
`run_in_background: true`, noting each task id:

- Codex: codex.md, "Prompted pass", `<dir>` = `<repo root>`,
  `<name>` = `codex`.
- Gemini: gemini.md, "The command", `<dir>` = `<repo root>`,
  `<name>` = `gemini`, `<timeout>` = 12m (20m on the fallback seat).

Then write Claude's own proposal to `<run folder>/claude.md`, answering
the same ask (`decide-propose.md`), **without opening their output
files**. Blindness is on Claude to preserve. The self-adversarial half of
the ask does more work than the cross-model comparison.

Validity per codex.md and gemini.md: Codex's `Verdict: PROPOSED`;
Gemini's `READ:` receipt with the brief's nonce. A failed leg gets one
retry; still missing → Notes, "One CLI down". Check the brief's sha256 is
unchanged (run.md).

## Step 3: extract cruxes and resolve the cheap ones

For each real divergence, write the **crux**: the factual question that
would collapse it. Then answer the cheap ones with the tools Claude
actually has: WebFetch the vendor's own docs, a read-only database
query for real data shapes and counts, `rg` / `ast-grep` for call sites,
whatever cross-repo search the project has for anything crossing a queue
or event boundary, analytics, billing and support tools when the crux is
about user or revenue behaviour rather than code.

Unresolved cruxes are a finding, not a gap: they mean the decision rests
on something genuinely unknown. Carry them forward.

## Step 4: anonymized cross-examination (one round only)

For each external leg, write a material file with the Write tool
(`<run folder>/x-codex.md`, `<run folder>/x-gemini.md`). First line:
`# <title> cross-examination (nonce <8 hex characters>)`. Then, under
these headings: THE BRIEF (verbatim); YOUR ORIGINAL PROPOSAL (that leg's
own step-2 proposal: each call is a fresh session, so without it "yours"
means nothing); APPROACH A and APPROACH B (the other two proposals,
**stripped of attribution**: models defer to named authorities, so never
"Claude's approach"); FACTS VERIFIED SINCE (the step-3 crux facts,
**minimized per egress.md**: aggregates, not customer-level rows or
quotes with names, emails, company names or IDs; for cross-repo facts,
repo, path and direction only, never matched code lines; never secrets).
Secret-scan both files.

```bash
cd "<run folder>" && umask 077 && cat "<shared dir>/prompts/decide-crossexam.md" x-codex.md > x-codex.prompt.md
```

For Gemini, fill `gemini-read-preamble.md` with the path of `x-gemini.md`
into `x-gemini.head.md`, then
`cd "<run folder>" && umask 077 && cat x-gemini.head.md "<shared dir>/prompts/decide-crossexam.md" > x-gemini.prompt.md`.
Launch both as in step 2, with `<name>` = `x-codex` and `x-gemini`.
Claude does the same against the other two, written to
`<run folder>/x-claude.md` before opening their replies. **One round, then
stop**: there is no SOUND verdict to converge toward, and round two is
drift.

## Step 5: the decision record

A dated decision record (ADR). Use the repo's existing ADR location if it
has one; otherwise `docs/decisions/YYYY-MM-DD-<slug>.md`, and say where
you put it:

1. **Decision + class** (from step 0).
2. **Options**: one section each: approach, what it bets on, strongest
   downside in the proposer's own words.
3. **Convergence** + the explicit "what might we all be missing" answer.
   Flag agreement as *unexamined default* until challenged.
4. **Cruxes**: resolved (evidence + source) and unresolved (what it would
   take).
5. **What changed in cross-examination**: who moved, on what.
6. **Recommendation, with the conflict of interest stated**: Claude
   authored one option AND ran the comparison. Name which is Claude's, and
   fact-check Claude's own option hardest.
7. **Revisit trigger**: the concrete observation that reopens this ("if X
   exceeds N", "second enterprise asking for Y"), never a date alone.
8. **Legs**: which models ran (the Gemini seat, and the default seat's
   reset time on a fallback), any leg missing or retried.

Run the gate check once more (gate.md), then present it as a decision for
the user to rule on. **This skill does not decide.** Record their choice and
reasoning in the ADR afterwards (the reasoning is what a future reader
needs).

## Step 6: close

Cleanup (run.md) once the record is written, success or failure: the run
folder holds the brief, proposals and crux facts. If the user named a run-log file,
append its line (run.md): legs and models, calls and wall-clock minutes per pass, whether
step 4 ran, how many legs changed their recommendation.

## Notes

- **One CLI down** → say so, offer the two-model version, and state
  plainly that divergence has no tiebreaker with only two proposers.
- **Medium-stakes decision** (step 0's definition) → one blind round and the record is enough;
  skip step 4 and say that you skipped it.
- **Step-3 crux facts are unreviewed**: Claude fetches them and nobody
  checks. If several public facts are load-bearing, run /tri-research on
  them; it leaves first-party facts (billing, database, support) to
  Claude alone, so re-derive those by a second query path.
- **Close the loop**: if the decision produces an implementation,
  /tri-plan then /tri-review are the next gates.
