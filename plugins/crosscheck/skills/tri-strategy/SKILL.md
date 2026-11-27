---
name: tri-strategy
description: Decide a business or strategy question with Claude, OpenAI Codex, and Google Gemini arguing from three deliberately different lenses: unit economics, competitive positioning, and execution capacity, over the same evidence pack. Produces a strategy memo with what each option bets on, cruxes resolved against real data, and a revisit trigger. Use when the user says "tri strategy", "strategy decision", "strategy with all three", or faces a hard-to-reverse business decision (pricing, packaging, market focus, build-vs-buy, hiring shape, GTM motion).
---

# Tri strategy (Claude + Codex + Gemini, three lenses)

Business sibling of /tri-decide. Same machinery, three changes: the models
argue from **assigned lenses**, not as generalists; they reason over an
**evidence pack Claude assembles** (they cannot see your business
systems); and **no number may be invented**.

> **Sibling skills.** `/dual-review`, `/tri-review` and the rest name the
> other skills in this set. Installed as the plugin, invoke them as
> `/crosscheck:<name>`; as plain copies, as `/<name>`. Either way their
> files sit next to this one, so "see /tri-review's Notes" means
> `../tri-review/SKILL.md` relative to this skill's base directory.

## Read this before running it

**Neither external leg can see the business.** Every Codex call passes
`--ignore-user-config`, so MCP servers wired in the user's Codex config
(billing, databases) never load, and the Gemini leg runs after the MCP
step in gemini.md ("MCP servers": disable exactly the enabled ones, re-enable
them at cleanup). An external leg holding production data tools next to
fetched pages and customer quotes is an exfiltration path. Both legs run
from empty directories and know only the pack, so the pack carries every
number they may use. It is not a read boundary: both sandboxes block
writes, not reads of local files, so keep business exports out of the repo
tree too. If the user declines the MCP step, do not claim the legs see
only the pack. Their priors skew hard to US venture-backed SaaS (grow at
all costs, move upmarket, land and expand), which is frequently wrong for
a bootstrapped team, a price-sensitive market or a non-US cost base. The
pack's own dated numbers describe the game this business is actually in.

So: **the evidence pack does the work**, and the value here is mostly
structure (forcing what-it-bets-on, the crux, the revisit trigger) and
only partly independent perspective. Say that honestly in the memo; never
present model consensus as evidence.

**Agreement is not signal**: three models on overlapping corpora converge
on the same strategy-blog consensus. Convergence = unexamined default,
challenge it. Divergence = the product. No numeric scoring (manufactured
precision).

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
`gemini-read-preamble.md`, `strategy-lens.md`, `strategy-crossexam.md`.

## Step 0: the gate, then the "don't use me" gate

Run the gate check (gate.md). Then classify against the three-gates bar
and say the class out loud:

- **Reversible or cheap** (a pricing test on new signups only, a
  campaign, a landing page, an email subject test): **stop.** Run it, read
  the result: an experiment answers in two weeks what deliberation cannot.
- **Hard to reverse** (repricing the existing base, a public commitment,
  sunsetting a module, a platform dependency, anything touching customer
  trust, contracts or a platform's API terms): proceed.
- **Medium stakes** (reversible within a quarter at a known cost, but
  touching revenue, existing customers' plans, or more than one team's
  work): proceed, and step 4 may be skipped (Notes).
- **Premise unverified** (it rests on an unchecked belief about what
  customers want or what a competitor charges): step 0b first.

Plus two questions code decisions don't have: **months to unwind** (not
"is it reversible": everything is, at a price) and **who bears the cost if
wrong**: the user, customers, or the team. Both go in the memo.

## Step 0b: verify the premise, before the pack or any vendor call

Check the unchecked belief with the live tools: billing data for what
segments pay, the product database for actual usage, a live fetch of a
competitor's pricing page, support transcripts for whether customers ever
asked. In-app ≠ API applies
to competitors' feature claims too. Then re-classify. Nothing has gone to
a vendor yet.

## Step 1: assemble the evidence pack (this is the skill)

Create the run folder (run.md, skill name `tri-strategy`) and two empty
leg directories, so neither external leg runs inside a repo:

```bash
umask 077 && mkdir -p "<run folder>/codex-cwd" "<run folder>/gemini"
```

Pull real data FIRST, then write ONE file, `<run folder>/pack.md`.
Sources:

- **Billing and revenue**: MRR, ARPA, churn and retention by segment,
  cohorts, plan mix. A segment split is usually the load-bearing cut.
- **Product database**: actual usage and feature adoption, account counts,
  who is really on what plan.
- **Analytics and search data**: acquisition shape, page performance,
  search position where the decision is marketing-side.
- **Support and sales transcripts**: verbatim customer quotes.
- **Existing reports**: if a warehouse rollup already answers part of it,
  use it rather than re-deriving.
- **Competitor pricing pages**, fetched live, never recalled.

The pack's first line is `# <title> (pack, nonce <8 hex characters>)`,
the nonce from `openssl rand -hex 4`. It holds: the decision as a scoped
question with a horizon; **every number inline, dated and
source-labelled** (no dashboard links: the other legs can't open them);
verbatim customer quotes, not summarized sentiment; hard constraints
(cash, who is actually free, what the user refuses to do, what was tried and
failed); and what "worked" looks like at a named date, as a number. It
also states the **information asymmetry**: Claude assembled it and holds
the live tools; the other two know only this file.

**Minimize before it leaves the machine** (egress.md): aggregates, not
customer-level rows; strip names, emails, company names and IDs from
quoted customer text; no secrets or credentials; a customer-level fact an
argument needs becomes an anonymized aggregate. Record the pack's sha256
and secret-scan it (run.md).

**If the public numbers are load-bearing, run /tri-research on them
first.** It is the only skill in the set that checks facts, but it
deliberately leaves first-party rows (billing, database, support) to
Claude alone and marks them `UNVERIFIED`, so it cannot catch a wrong
internal number: re-derive each load-bearing first-party figure yourself
by a second query path. Without both, a wrong figure propagates through
both critiques untouched (they are forbidden from inventing numbers, so
they faithfully reason from yours) and lands in the memo.

## Step 2: three lenses, in parallel, blind

Identical pack to all three, **a different lens each**:

| Lens | Argues from |
|---|---|
| **Unit economics** | margin, payback, ARPA, cost to serve, P&L in 12 months |
| **Competitive positioning** | vs the competitors the pack names, what it signals, what it forecloses |
| **Execution capacity** | can this team ship and support it, opportunity cost, what breaks if the timeline doubles |

Rotate the pairing across runs and **record it**. **A lens split is not a
model split**: if economics and positioning disagree, that is the lenses
working by construction. Never write "the models disagreed" for what the
assignment guaranteed. Real model disagreement shows up only within a
lens, or in step 4.

Fill `strategy-lens.md` once per external leg with its lens
(`codex.lens.md`, `gemini.lens.md`), then:

```bash
cd "<run folder>" && umask 077 && cat codex.lens.md pack.md > codex.prompt.md
```

For Gemini, fill `gemini-read-preamble.md` with the pack's absolute path
into `gemini.head.md`, then:

```bash
cd "<run folder>" && umask 077 && cat gemini.head.md gemini.lens.md > gemini.prompt.md && { grep -c '<FILL:' gemini.prompt.md codex.prompt.md || true; }
```

Both counts must be `0`. Run the Gemini MCP step (gemini.md, "MCP
servers"), the Codex probe (codex.md) and the Gemini
preflight (gemini.md), then launch the external legs in the background
FIRST, each as a Bash call with `run_in_background: true`, noting each
task id:

- Codex: codex.md, "Prompted pass", `<dir>` = `<run folder>/codex-cwd`
  with `--skip-git-repo-check`, `<name>` = `codex`.
- Gemini: gemini.md, "The command", `<dir>` = `<run folder>/gemini`,
  `<name>` = `gemini`, `<timeout>` = 12m (20m on the fallback seat).

Then write Claude's lens case to `<run folder>/claude.md` **without
opening their output**. Validity per codex.md and gemini.md (Codex's
`Verdict: ARGUED`; Gemini's `READ:` receipt with the pack's nonce). A
failed leg gets one retry; still missing → Notes. Check the pack's sha256
is unchanged.

**Use only numbers in the pack** is non-negotiable: fabricated benchmarks
are the first LLM failure mode on business questions, and unlike a wrong
claim about code, nothing else in this workflow catches it.

## Step 3: cruxes and MISSING FACTS

Collect every MISSING FACT plus the factual question behind each real
disagreement, then **answer the cheap ones with the live tools**:
billing data for willingness to pay by segment, the product database for
actual usage, a live fetch for competitor pricing, support transcripts for
whether customers ever asked.
Most strategy arguments are factual disagreements in costume; "will
this segment pay $X" is usually already answerable.

Unresolved ones carry forward as named unknowns, with what would resolve
them.

## Step 4: anonymized cross-examination (one round)

For each external leg, write a material file with the Write tool
(`<run folder>/x-codex.md`, `<run folder>/x-gemini.md`). First line:
`# <title> cross-examination (nonce <8 hex characters>)`. Then, under
these headings: THE EVIDENCE PACK (verbatim); YOUR ORIGINAL CASE (that
leg's own step-2 case: each call is a fresh session); CASE A and CASE B
(the other two cases, stripped of **both attribution and lens label**:
labelling a case "the economics one" invites concession instead of
thought); FACTS VERIFIED SINCE (the step-3 facts, **minimized** by the
same rule as the pack). Secret-scan both files.

```bash
cd "<run folder>" && umask 077 && cat "<shared dir>/prompts/strategy-crossexam.md" x-codex.md > x-codex.prompt.md
```

For Gemini, fill `gemini-read-preamble.md` with the path of `x-gemini.md`
into `x-gemini.head.md`, then
`cd "<run folder>" && umask 077 && cat x-gemini.head.md "<shared dir>/prompts/strategy-crossexam.md" > x-gemini.prompt.md`.
Launch both as in step 2, with `<name>` = `x-codex` and `x-gemini`.
Claude does the same, written to `<run folder>/x-claude.md` before opening
their replies. **One round, stop.**

## Step 5: the strategy memo

A dated memo. Use the user's existing docs location for decisions if
there is one; otherwise `docs/decisions/YYYY-MM-DD-<slug>.md`, and say
where you put it:

1. Decision, class, **months to unwind**, **who bears the cost**.
2. **Evidence pack summary**: the numbers it rests on, sourced and dated,
   so a later reader can see if they moved.
3. **Three cases**: each labelled lens + model, bet, strongest downside
   in its own words.
4. **Convergence**: flagged as unexamined default, plus "what might all
   three of us be missing".
5. **Cruxes** resolved (evidence + source) and unresolved; keep the
   MISSING FACTS list visible even once resolved: it shows which parts
   were data-free.
6. **What changed in cross-examination.**
7. **Recommendation with two disclosures**: which case Claude authored,
   AND that Claude built the evidence pack and holds the tools. Claude's
   own case gets the harshest fact-check.
8. **Revisit trigger**: a metric, a threshold, and who would notice.
   Never a date alone.
9. **Legs**: the lens pairing, which models ran (the Gemini seat, and
   the default seat's reset time on a fallback), any leg missing.

**Out of scope, say so:** the user's conviction, team morale, investor and
partner politics, risk appetite. The models can't see these and they often
decide the matter. They are the user's input, not this skill's.

Run the gate check once more (gate.md), then present it as a decision for
the user to rule on. **This skill does not decide.** Record their choice AND
reasoning afterwards: the reasoning is what makes the revisit trigger
interpretable.

## Step 6: close

Cleanup (run.md) once the memo is written, success or failure: the run
folder holds the pack, which carries business data. If the user named a run-log
file, append its line (run.md): lens pairing, models, calls and wall-clock minutes per
pass, whether step 4 ran, how many legs changed their recommendation.

## Notes

- Sandbox flags are mandatory even though nothing is built: the pack holds
  fetched pages and customer quotes, so it is still untrusted input.
- **One CLI down** → run two lenses and **name the missing lens**: it is
  precisely the blind spot the memo will carry.
- **Medium stakes** (step 0's definition) → skip step 4 and say so. Never skip the evidence pack
  or the no-invented-numbers rule; without them this is three chatbots
  agreeing.
- **Decision produces a build** → /tri-plan then /tri-review.
