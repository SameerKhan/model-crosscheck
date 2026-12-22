---
name: tri-strategy
description: "Decide a hard-to-reverse business question with Claude, OpenAI Codex and Google Gemini arguing three assigned lenses (unit economics, competitive positioning, execution capacity) over one evidence pack of real, dated numbers. Produces a strategy memo: the cases, what each bets on, the open questions, a recommendation and a revisit trigger. You decide. Lets you pick the Codex and Gemini models first. Use when the user says 'tri strategy', 'strategy decision', 'strategy with all three', or faces pricing, packaging, market focus, hiring shape or go-to-market."
---

# Tri strategy (Claude + Codex + Gemini, three lenses)

The business sibling of /tri-decide, with three differences: each model argues
an **assigned lens**, all of them reason over an **evidence pack** Claude
assembles, and **no number may be invented**.

**What it is worth.** The outside models cannot see the business. They know
the pack and nothing else, and their instincts lean towards venture-backed US
software companies, which is often wrong for a small or bootstrapped team or
a price-sensitive market. So the pack does most of the work. Say that in the
memo, and never present agreement between models as evidence: on a question
with no ground truth it is one opinion sampled three times.

## Before step 0: read the shared files

Only this file is loaded for you. `<shared dir>` is the absolute path of
`<this skill's base directory>/../../crosscheck-shared`; write it out in full in every
command, because commands run from the target repo. If
`../../crosscheck-shared/gate.md` is missing, stop: the install is incomplete (README,
"Install"). Read these in full now; their rules are part of this skill:

- `<shared dir>/gate.md`
- `<shared dir>/options.md`
- `<shared dir>/run.md`
- `<shared dir>/codex.md`
- `<shared dir>/gemini.md`
- `<shared dir>/egress.md`

Installed as a plugin, the other skills named here are
`/crosscheck:<name>`; as plain copies, `/<name>`.

## 0. Is this worth three models?

Do the gate check (gate.md). Then take the first line that fits, and say
which one out loud:

1. **It rests on an unchecked belief** about what customers want or a
   competitor charges. Check it now, before the pack: billing data, product
   usage, the competitor's live page, support conversations. Then start this
   list again. If it cannot be checked, tell the user and stop, or go on with
   it named in the pack as a MISSING FACT.
2. **Hard to reverse:** repricing existing customers, a public commitment,
   ending a product, a platform dependency, anything that touches customer
   trust or contracts. Do every step.
3. **Medium:** undone within a quarter at a known cost, but touches revenue,
   existing customers or more than one team. Skip step 4 and say so.
4. **Cheap to reverse:** a test on new signups, a campaign, a landing page.
   Stop. Run it and read the result.

For 2 and 3 also record **months to unwind** and **who pays if it is wrong**
(the user, customers, the team). Then preflight and the menu or the stated
choices (options.md).

## 1. The evidence pack

Make the run folder (run.md) and two empty directories in it, `codex-cwd` and
`gemini-cwd`. Pull real data first. Use **read-only access and read-only
queries**, ask for aggregates rather than rows, and never change anything in
a business system. Sources: billing (revenue, churn and retention by segment,
plan mix), the product database (real usage), analytics and search, support
and sales conversations, existing reports, competitors' pages fetched live.

Write `<run folder>/pack.src.md`. First line `# <title>`. Then:

- the decision as a scoped question with a horizon;
- **every number as its own line with an ID**: `F1 | value | what it measures
  | source | date`. No dashboard links: the others cannot open them;
- short customer quotes, word for word, with names, emails, companies and IDs
  removed;
- hard constraints: cash, who is free, what the user refuses to do, what was
  tried and failed;
- what "worked" looks like, as a number at a date;
- one line saying Claude chose this evidence and holds the live tools.

**One yes before anything leaves.** Show the user the list of figures and
quotes in the pack, name the companies that will receive them in this run,
add that Gemini has web search that cannot be turned off, and wait. Remove what they refuse. Nobody to ask: leave out every first-party figure
and quote, ratios and ranges too, and say so in the memo. If too little is
left to argue from, stop.

**Check the numbers that carry the decision.** Internal ones: derive each a
second way. Public ones: run /tri-research first. Nobody else can catch a
wrong figure here, because the other models are told to trust the pack.

```bash
bash "<shared dir>/bin/freeze.sh" "<run folder>/pack.src.md" "<run folder>/pack.md" && bash "<shared dir>/bin/scan.sh" "<run folder>/pack.md"
```

## 2. Three lenses, blind, in parallel

| Lens | Argues from |
|---|---|
| **Unit economics** | margin, payback, revenue per account, cost to serve, the P&L in 12 months |
| **Competitive positioning** | the competitors in the pack, what the move signals, what it rules out |
| **Execution capacity** | can this team ship and support it, what it displaces, what breaks if it takes twice as long |

Assign by the last digit of today's date: 0 to 3, Claude, Codex, Gemini take
the lenses in table order; 4 to 6, Codex, Gemini, Claude; 7 to 9, Gemini,
Claude, Codex. Record it. If two lenses disagree, that is the split working,
not the models disagreeing.

Fill `strategy-lens.md` for each outside leg (`codex.lens.md`,
`gemini.lens.md`) and `gemini-read-preamble.md` with the pack's path
(`gemini.head.md`).

| `<name>` | `--dir` | Parts for `join.sh` | Receipt | `--verdict` |
|---|---|---|---|---|
| `codex` | `<run folder>/codex-cwd` | `codex.lens.md` `@pack.md` | none | `ARGUED` |
| `gemini` | `<run folder>/gemini-cwd` | `gemini.head.md` `gemini.lens.md` | `pack.md`, prefix `READ: ` | `ARGUED` |

Launch both (run.md); Gemini also gets `--read "<run folder>/pack.md"`. Then
write Claude's case to `<run folder>/private/claude.md` before opening
theirs. Afterwards run `freeze.sh --check "<run folder>/pack.md"`, and check
that every figure in every case has an F-number that says what the case claims.
Strike any that does not and name it in the memo.

## 3. Missing facts and cruxes

Collect every MISSING FACT and the factual question behind each real
disagreement. Answer the cheap ones with the live tools, read-only. Most
strategy arguments are factual disagreements in costume. What stays unknown
goes forward by name, with what would settle it. New figures get new
F-numbers. Before step 4 show the user each new first-party value and wait for
a yes, or leave it out.

## 4. Cross-examination, one round

For each outside leg write `x-codex.src.md` and `x-gemini.src.md` in the run
folder. First line `# <title>, cross-examination`. Then, under these headings:
THE EVIDENCE PACK; YOUR ORIGINAL CASE; CASE A and CASE B (the other two, with
the author **and** the lens name removed: "the economics one" invites a nod
instead of thought); FACTS VERIFIED SINCE. With only two cases there is only a
CASE A: say so in the file. Freeze each to `x-codex.md` and `x-gemini.md`, and
scan them. Fill the Gemini preamble with that path as `x-gemini.head.md`.

| `<name>` | Parts | Receipt | `--verdict` |
|---|---|---|---|
| `x-codex` | `<prompts>/strategy-crossexam.md` `@x-codex.md` | none | `CHANGED\|UNCHANGED` |
| `x-gemini` | `x-gemini.head.md` `<prompts>/strategy-crossexam.md` | `x-gemini.md`, prefix `READ: ` | `CHANGED\|UNCHANGED` |

`<prompts>` is `<shared dir>/prompts`; directories as in step 2. Gemini also
gets `--read "<run folder>/x-gemini.md"`. Claude does
the same in `<run folder>/private/x-claude.md` before opening the replies. One
round, then stop.

## 5. The memo

Run the gate check again. Write the memo in the run folder:

1. The decision, its class, months to unwind, who pays if it is wrong.
2. The numbers it rests on, dated, so a later reader can see what moved.
3. The cases (three, or two if a leg was missing): lens and model, the bet, the worst downside in its own
   words.
4. Where they agreed, marked as an unexamined default, and what all of them
   may be missing.
5. Cruxes settled and open. Keep the MISSING FACTS list even when settled: it
   shows which parts had no data.
6. What changed in step 4.
7. A recommendation, saying which case Claude wrote and that Claude also
   built the pack. Check that case hardest.
8. The first step: the smallest thing to do now that would show the bet is
   wrong, before the expensive part starts.
9. A revisit trigger: a metric, a threshold, and who would notice.
10. The models and efforts, the lens assignment, any leg missing.

Say what is out of scope: the user's conviction, morale, investors, appetite
for risk. The models cannot see these, and they often decide the matter.

Show it to the user and ask for their ruling and where to save it. It holds
business figures, so suggest a private place, never a public repo. Add their
choice and reasons. Do not commit it unless asked.

## 6. Close

Clean up (run.md): the run folder holds business data. Write the run-log line
if there is a log.

**A leg missing after its retry:** go on with two lenses and name the missing
one: it is the memo's blind spot. **If this leads to a build,** /tri-plan is
next, then /tri-review.
