# How each command works

[Back to the README](../README.md)

Every command starts the same way: it checks which Claude model you are on, asks
which outside models to use, and scans what it sends for known kinds of
passwords and keys. The `dual` commands use Claude and Codex. The `tri`
commands add Gemini.

## Plans: `/dual-plan` and `/tri-plan`

You get a plan that rival models have tried to break, before any code is
written.

1. Claude writes the plan, with a table of everything it assumes about your
   code and how each assumption was checked.
2. Codex checks that table first.
3. The other models read the plan against your code and answer two separate
   questions: **is this right?** and **would you allow this to run?**
4. Claude checks each point against the code, fixes the plan, and sends it
   back, for up to three rounds.
5. You approve the plan. Only then does Claude build it.
6. `/dual-review` or `/tri-review` checks the finished change against the plan.

If they still disagree after three rounds, you see the disagreement and decide.

## Reviews: `/dual-review` and `/tri-review`

You get one list of problems, each checked against the code.

1. Every model reviews the same frozen copy of the change. Claude writes down
   its own findings before it opens anyone else's.
2. Code changes, unless small and low-risk, get a second Codex pass that looks
   past the changed lines: who else uses this, who loses something that worked,
   and what happens on a retry or a failure.
3. Changes to instructions, docs or settings get an extra pass that follows
   them step by step. Changes that get run, such as deploy scripts, get an
   extra pass on what could go wrong when they do.
4. Claude checks every finding, including the ones everyone agreed on.
5. If Claude rejects a finding, the model that raised it gets one chance to
   defend it.

The report grades each finding **BLOCKER**, **SHOULD** or **NIT**, and tags who
found it, such as `[codex+gemini]`. Anything still argued over is marked
`[disputed]`, with both sides.

## Technical choices: `/tri-decide`

Use it for choices that are hard to undo, such as a database or a framework.
If yours is easy to undo, the command tells you so and stops.

1. All three models suggest an approach without seeing the others.
2. Claude looks up the facts that would settle their differences.
3. Each model then questions the other suggestions, without knowing who wrote
   them.

You get a written record: the options, what each one is betting on, a
recommendation, and what should make you look at it again. It says which option
was Claude's own. You make the decision.

## Business choices: `/tri-strategy`

Use it for pricing, packaging, or which market to go after. The other models
can't see your business, so three things change:

- **All three choose the evidence.** Codex and Gemini first see the decision and
  a list of what data you have, without any values, and say what they need. You
  see that list and say yes before it is sent. Otherwise Claude
  would be picking the numbers, and so the answer.
- **All three get the same facts:** real numbers, each with a date and a source.
  You see the figures and quotes and say yes before they are sent. Anything you
  hold back is held back from Claude's case too.
- **Each model argues from one angle:** money, competition, or what your team
  can really deliver.

No model may make up a number. Anything missing is listed as missing. You get a
memo with the case from each angle, the open questions, and a recommendation.

## Facts: `/tri-research`

Use it before you rely on outside facts, such as a competitor's price.

1. Claude lists every claim with its source, its date and the exact words on the
   page.
2. Codex opens every source again. Gemini, which can't open web pages, checks
   saved copies and searches for anything that contradicts them.
3. Claude opens the page again for every claim that was not confirmed.

Each claim ends with a status, such as confirmed, corrected or disputed.

### A real example

The question was what Buffer charges per channel:

| Claim | Value | Words on the page | Status |
|---|---|---|---|
| Essentials, paid monthly | ~~$5~~ **$6 a month** | "$6 / month" | Corrected |
| Essentials, paid yearly | $5 a month ($60 a year) | "billed annually" | Confirmed by 2 |

Two of the three models answered "$5". One meant the monthly price and one meant
the yearly price. Counting votes would have given the wrong monthly price, so
disputes are settled by reading the page again. (Prices are from the day of the
test and may have changed.)

## Using them together

For something big and hard to undo, each result can feed the next:

| Step | Command | What it gives you |
|---|---|---|
| 1 | `/tri-research` | facts you can trust |
| 2 | `/tri-strategy` | a decision based on them |
| 3 | `/tri-plan` | a plan that has been tested |
| 4 | `/tri-review` | a checked change, ready to merge |

Most work needs only one of these.

## When agreement means something

- **For code and facts, agreement is a good sign.** There is a right answer to
  check. Two unrelated models pointing at the same line is usually a real bug.
- **For designs and strategy, it is not.** The models learned from much of the
  same text, so they can share the same habit. These commands question easy
  agreement and focus on the differences.
