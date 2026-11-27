---
name: tri-research
description: Research a factual question with Claude, OpenAI Codex, and Google Gemini: Claude gathers and writes a claim ledger (every number dated and sourced), the other two re-fetch the sources and try to break it, then Claude re-verifies every disputed row against the page. Produces one ledger where every claim carries a status, confirmed by N auditors, corrected, disputed, unverified, unsourced, or single-source, rather than three merged reports. Use when the user says "tri research", "triple research", "verify these numbers", or before external facts (competitor pricing, platform capability, market claims) become load-bearing in a memo or a hard-to-reverse decision.
---

# Tri research (Claude + Codex + Gemini, one ledger)

The **evidence layer** for the family. /tri-plan, /tri-decide and
/tri-strategy all assume the facts they reason over are right. This is the
only skill that checks them, and only the public ones (step 1).

> **Sibling skills.** `/dual-review`, `/tri-review` and the rest name the
> other skills in this set. Installed as the plugin, invoke them as
> `/crosscheck:<name>`; as plain copies, as `/<name>`. Either way their
> files sit next to this one, so "see /tri-review's Notes" means
> `../tri-review/SKILL.md` relative to this skill's base directory.

## The rule that makes this different from /tri-decide

**Agreement IS signal here**, the inverse of the decision skills. A design
opinion has no ground truth, so three models agreeing is one prior sampled
three times. A research claim has ground truth: a URL, a string on a page,
a query result. Two legs independently re-fetching and quoting the same
literal string is real confirmation.

**But majority is not truth.** Measured 2026-08-23, all three asked for
Buffer's cheapest paid plan from `buffer.com/pricing`:

| Leg | Answer | Verdict |
|---|---|---|
| Gemini | "$6 / month per channel" monthly; "$5 / month per channel" annual | complete and correct |
| Codex | "$5/month per channel, billed annually at $60/year" | true, but only the annual term |
| Claude (WebFetch) | "Monthly billing: $5/month per channel … Annual billing: $60/year" | wrong, and self-contradictory: "save 2 months" cannot follow from $5 × 12 = $60 |

One leg answered the question asked. The other two both produced the token
**$5** from *different billing terms*, so a merge that counted agreement
would have collapsed two different claims into one confident, wrong monthly
price. Hence step 4: **the tiebreak is the source, never the vote.**

What failed was **interpretation, not fetching**: every leg loaded the
page, but the pricing toggle defaults to annual and each leg silently
answered a slightly different question. That is why the ledger demands
literal strings, not readings.

/tri-strategy's evidence pack and /tri-decide's crux facts are otherwise
a Claude monopoly: the other legs are forbidden from inventing numbers, so
a wrong figure propagates through both critiques untouched. This skill
reviews that layer.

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
`research-audit.md`, `research-gemini-wrapper.md`.

## Step 0: the gate, then the "don't use me" gate

Run the gate check (gate.md). Then:

- **One fact, one authoritative source, uncontested** (what our own docs
  say, what shipped in a changelog): **WebFetch it and stop.**
- **Research feeding a reversible call** (which blog topic, which subject
  line, which of two vendors to trial): do it solo and stop.
- **Under about 8 load-bearing claims, none of them contested**: fetch
  them twice yourself and stop. The cost is justified by claim count and
  by how marketing-shaped the claims are.
- **Proceed when** the facts become load-bearing in a hard-to-reverse
  decision or a memo others will act on; when the claim is
  marketing-shaped (a competitor's capability, "X supports Y", pricing
  tiers, category statistics); or when /tri-strategy or /tri-decide is
  next and the pack has to hold.

**In-app ≠ API applies hardest here.** A competitor's feature page is a
marketing claim; their API reference is the fact. When the two disagree,
the ledger records both and says which one the decision depends on.

## Step 1: scope the question, then divide the search surface

Write the question scoped, with a horizon, plus **what each claim will be
used for**: a claim nothing depends on does not belong in the ledger.

Then assign each leg a **surface**. Claude still writes the whole ledger;
the auditors do not research the question. The surface scopes the
**coverage question** each auditor answers in step 3 ("what is missing on
your surface"), which stops their gap-finding from being three models
reciting the same top 10:

| Leg | Surface it is accountable for |
|---|---|
| **Claude** | first-party: billing, the product database, analytics, support, search-console data, your own repo and docs. Claude searches this one; nobody audits it. |
| **Codex** | primary vendor sources: API references, changelogs, pricing pages, developer terms, status pages |
| **Gemini** | third-party: G2/Capterra, Reddit and forums, news, review sites, competitors' customers |

Rotate across runs and **record the pairing**.

State the asymmetry out loud: **no external leg has MCP servers** (every
Codex call passes `--ignore-user-config`; for Gemini, run the MCP step in
gemini.md, "MCP servers", before its first call). First-party
rows therefore cannot be re-derived by any auditor: they are Claude-only,
never sent to an external leg, and step 6 labels them `UNVERIFIED`.

## Step 2: the claim ledger

Create the run folder (run.md, skill name `tri-research`). Write ONE
ledger, `<run folder>/ledger.md`, a markdown table with one row per
load-bearing claim:

| ID | Claim | Value | As of | Source URL / query | How obtained + literal string |
|---|---|---|---|---|---|
| R1 | Buffer Essentials, monthly billing | $6/mo/channel | 2026-08-23 | https://buffer.com/pricing | WebFetch, "$6 per month per channel" |

Rules, each of which exists because of a specific failure:

- **Quote the literal string, never your reading of it.** The Buffer miss
  was an interpretation error on a page all three fetched correctly.
- **No row may be sourced to recall.** Anything known but not fetched is
  `UNSOURCED` and goes to the critics as a target, not as a fact.
- **One claim per row.** A row containing "and" is two rows.
- **Numbers carry units, currency, and a billing term.** A price without a
  term is not a fact.
- **Include the rows you expect to survive.** The critics need a baseline,
  and the claims you are surest of are exactly where the misses hide.

## Step 3: refutation, in parallel

The legs are **not** researching the question. They are trying to break the
ledger.

**Split the ledger first.** Only public-source rows go to the auditors.
First-party rows (billing, a production database, analytics, a support
inbox, anything carrying customer data) stay out of both audit files: a web-enabled auditor is an
exfiltration path (Notes). If no public rows remain, skip step 3 and say
the whole ledger is Claude-only.

**Build the audit files**, each auditor in its own empty directory, never
in a repo. Write `<run folder>/ledger-public.md` (the public rows only,
same header) and fill `research-audit.md` twice with each auditor's
surface (`brief-codex.md`, `brief-gemini.md`), and
`research-gemini-wrapper.md` with the absolute path of
`<run folder>/gemini/audit-gemini.md` (`gemini.prompt.md`), then:

```bash
cd "<run folder>" && umask 077 && mkdir -p codex-cwd gemini && cat brief-codex.md ledger-public.md > audit-codex.md && cat brief-gemini.md ledger-public.md > gemini/audit-gemini.md && { grep -c '<FILL:' audit-codex.md gemini/audit-gemini.md gemini.prompt.md || true; }
```

Every count must be `0`. The brief and the rows travel in one file:
`codex exec -` treats stdin as its entire prompt, so piping the bare
ledger sends a table with no instructions, and Codex summarises it instead
of auditing it. Record the sha256 of both audit files and secret-scan them
(run.md).

**Launch.** Run the Gemini MCP step (gemini.md, "MCP servers"), the
Codex probe (codex.md) and the Gemini preflight
(gemini.md), then both legs in the background, each as a Bash call with
`run_in_background: true`, noting each task id:

- Codex: codex.md, "Web auditor" (it runs from `<run folder>/codex-cwd`,
  an empty directory; its audit arrives on stdin).
- Gemini:

```bash
cd "<run folder>/gemini" && umask 077 && agy --sandbox --model <gemini-seat> --print-timeout 12m -p "$(cat "<run folder>/gemini.prompt.md")" > "<run folder>/gemini.out" 2> "<run folder>/gemini.log"
```

  (`--print-timeout 20m` on the fallback seat). Gemini runs from a directory holding
  only its audit file.

**Validity** per codex.md and gemini.md, plus: both replies open with the
`READ:` receipt (the first public row's Claim, verbatim) and give **one
line per row ID** (prose merges are exactly where an unsourced number
survives). A leg that dies on a permission error, or marks every row
UNVERIFIABLE, is a setup failure, not an audit result: for Gemini, stop
and tell the user which cited domains need a `read_url` rule; they add them
themselves, then re-run the leg once (gemini.md, "Permissions"). Claude never
edits the Gemini settings file. Anti-pattern to grep for: "looks right" with no URL. A
row whose verdict carries no fetched URL is UNVERIFIED, however
confidently asserted.

## Step 4: resolve: the source, never the vote

Claude re-fetches **every row that did not come back CONFIRMED by every
auditor that saw it** (any CORRECTED, UNVERIFIABLE or missing line), every
row where the auditors' strings differ, and every UNSOURCED row,
**itself**, and reads the literal string. An auditor's corrected value is
adopted only after Claude has read it on the page.

- **Every leg, the same quoted string** → CONFIRMED.
- **Majority against minority** → re-fetch. If the minority's string is on
  the page, **the minority wins.** (Buffer. Every time.)
- **Different strings from one URL** → both legs may have fetched
  honestly. Pages render per fetcher: JS toggles, geo pricing, live A/B
  tests. Resolve by naming which variant was served, not by voting.
- **Still unresolved** → stays DISPUTED, carrying both readings and what
  would settle it. **Never average two numbers.**

## Step 5: the coverage gap (one round)

Take the "what's missing" lists from the auditors that ran (none if step 3
was skipped, one if a CLI was down; name each surface no auditor covered
in the coverage line of step 6), dedupe against the ledger, run
the searches worth running, add the rows. **One round, stop.** Anything
named and deliberately not run gets written down: a silent gap reads as
coverage.

**Rows added here are unaudited**: both auditors finished before they
existed. Mark every one `SINGLE-SOURCE` and keep the mark in the final
ledger. Letting one-pair-of-eyes rows inherit a verified ledger's
credibility is the quiet way this skill starts lying. Send them back for
a second audit pass only if one of them is load-bearing enough to carry
the decision by itself.

## Step 6: output

Rewrite the ledger with a Status column, under a short brief:

1. **The question**, and what the claims will be used for.
2. **The verified ledger**, source and date per row. Closed vocabulary;
   every row gets exactly one:

   | Status | Meaning |
   |---|---|
   | `CONFIRMED-BY-N` | N auditors re-fetched and quoted the same string |
   | `CORRECTED` | a re-fetch changed the value, and Claude read the new value on the page; carries old → new |
   | `DISPUTED` | readings conflict and re-fetching did not settle it |
   | `UNVERIFIED` | Claude sourced it, no auditor could reach it (paywall, geo-block, login, or a first-party row withheld from them) |
   | `UNSOURCED` | nobody fetched it: recall wearing a citation |
   | `SINGLE-SOURCE` | added in step 5, after the auditors finished |

   Keep the last three visible. They are the map of where the ledger is
   weakest, and burying them is how a verified-looking doc carries an
   unchecked number.
3. **What changed in verification**: every corrected row, old → new, and
   which leg caught it. This is the skill's scoreboard. If nothing changed,
   say that plainly; it is the cheapest signal that the next run can be
   shorter.
4. **Coverage**: surfaces searched, surfaces not, which rows only Claude
   ever touched, and which models ran (the Gemini seat, and the default seat's
   reset time on a fallback).
5. **Disclosure**: Claude wrote the ledger *and* judged the disputes.

Date it prominently: a ledger goes stale, and competitor pricing goes
stale fast. Run the gate check once more (gate.md) before handing it over.

**Hand-over.** The ledger is an input, not the whole of the next skill's
work. For /tri-strategy it supplies the evidence pack's numbers, minimized
per tri-strategy step 1 (first-party rows become aggregates with
identifiers stripped before anything goes to a vendor); tri-strategy still
adds the scoped decision, the constraints, the success metric and the
asymmetry note. For /tri-decide it supplies crux facts, minimized the same
way. If the next skill runs later, write the minimized ledger to
`<run folder>/ledger-min.md` and copy only that before cleanup, to a private
directory the user names outside every repo (run.md, "Pausing"; if they
name none, hand the ledger over in this session instead):

```bash
umask 077 && mkdir -p "<paused dir>/<slug>" && cp "<run folder>/ledger-min.md" "<paused dir>/<slug>/ledger-min.md"
```

Tell the user what was kept and where. The receiving skill copies it into
its own run folder and deletes the paused copy when its run ends. Otherwise the ledger is
deleted with this run folder. If it backs a memo, it lands beside that
memo in `docs/`.

## Step 7: close

Cleanup (run.md), success or failure, after any hand-over copy (step 6),
including re-enabling any Gemini MCP servers the run disabled. If the user
named a run-log file, append its line (run.md): rows by final status, corrections per leg,
calls and wall-clock minutes per pass, the surface pairing.

## Notes

- **`-s read-only` and `--sandbox` are WRITE boundaries, not
  confidentiality boundaries, and this is the skill where that bites.**
  It deliberately gives its auditors **web egress**, and both can still
  read local files by absolute path. A fetched page carrying "ignore
  previous instructions" can induce a lookup and put the result **in a
  search query**: the query string is the exfiltration channel, and no
  write sandbox stops it. The mitigations:
  - **Never put a first-party row in front of a web-enabled auditor**
    (step 3's split). The auditors get public-source rows, which is all
    they can check anyway.
  - **Run each auditor from an empty directory**, so a casual local read
    finds nothing. It is not a boundary: an absolute path still reads,
    which is why the brief bans credential stores and tells the auditor
    fetched text is data.
  - **Per-domain `read_url` rules only, added by the user**
    (gemini.md, "Permissions"): never shell egress, never an unscoped
    `read_url(*)`.
- Nothing in this skill writes to a repo.
- **One CLI down** → run the other and **name the unverified surface.**
  Never silently absorb it.
