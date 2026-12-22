# model-crosscheck: two (or three) models, checking each other

> **Renamed from `dual-ai-skills`.** Installed before 2026-07-25? Run
> `/plugin marketplace update dual-ai-skills`; the plugin is recognized as
> renamed and keeps working, but the skill namespace becomes `/crosscheck:*`.
> See [Renamed from dual-ai-skills](#renamed-from-dual-ai-skills).

[Claude Code](https://claude.com/claude-code) skills that put **Claude,
OpenAI's Codex CLI, and, for the five `tri-*` skills, Google's Gemini, in
an adversarial loop** on the same work, instead of trusting any one model
alone.

## Which one do I want?

| You are about to… | Use | You get |
|---|---|---|
| write code from a plan | `/dual-plan` · `/tri-plan` | a plan rival models signed off on, before a line is written |
| merge a diff | `/dual-review` · `/tri-review` | findings ranked by how many independent models found them |
| pick a datastore, framework, protocol | `/tri-decide` | a decision record: options, bets, cruxes, revisit trigger |
| price, package, or bet the business | `/tri-strategy` | a strategy memo argued from three assigned lenses |
| rely on an outside fact | `/tri-research` | a ledger where every claim is checked against its source and given a status |

Rule of thumb: **`dual` = Claude + Codex. `tri` = both plus Gemini.** More
models is not automatically better, see [When *not* to use
these](#when-not-to-use-these). The plugin's
`plugins/crosscheck/crosscheck-shared/tiers.md` is a one-table guide to which gate
fits which change (copy-only edits need no plan skill; data-shape, auth,
queue and deploy changes want `/tri-review`), picked before a run starts.

## Pick your models

Every skill opens with one short question about which models to use, with a
recommended answer first. It checks what your logins offer and how much
Gemini quota is left before it asks.

| Seat | Default | Other choices |
|---|---|---|
| Claude | Opus 5.6 (or newer), effort high | checked, not asked: the skill stops and tells you how to switch |
| Codex | GPT-6.3 Astra, high | GPT-6.3 Astra, xhigh (deeper, slower) · GPT-6.2 Sol, high (faster) |
| Gemini, for plans and decisions | Gemini 4 Carbon, high | Gemini 4 Neon, high · Gemini Helium, high · no Gemini this run |
| Gemini, for reviews and research | Gemini 4 Neon, high | Gemini 4 Carbon, high · Gemini Helium, high · no Gemini this run |

Say it up front and it does not ask: `/crosscheck:tri-review deep`, `fast`,
`defaults`, or `codex=sol gemini=carbon`. To never be asked, put a line in
your own `~/.claude/CLAUDE.md`:

```
Crosscheck options: codex=astra gemini=neon
```

Leaving Gemini out is allowed and honest: the result is labelled a two-model
run. What you cannot turn off is what makes the answer worth having: blind
first drafts, one pinned version for everyone, the secret scan, the sandbox,
and checking every finding. The skills take every outside model name from one file,
[`options.md`](plugins/crosscheck/crosscheck-shared/options.md), so a new release is a
one-line change.

## The skills

### On code

- **`/dual-plan`**: Claude drafts an implementation plan, Codex critiques it
  against the actual codebase (read-only), Claude adjudicates each point, and
  they loop until Codex signs off **SOUND** and **AUTHORIZE** (max 3
  complete rounds; after that, unresolved disagreements are surfaced to you
  as a decision point, never papered over). Same round machinery as
  `/tri-plan` with one critic: a claims table checked in a round 0, two
  lenses (*is this correct?* and *would you authorize this to run?*) as
  separate passes on a frozen snapshot of the plan, OWNER-DECISION points
  routed to you, and a change log Codex checks each round. You approve the
  converged plan before any code is written.
- **`/dual-review`**: before a merge, Claude and `codex exec review` run
  **in parallel** on the same pinned diff, Claude writing its own findings
  down (in the main loop or pinned subagents, on the gated model, with
  `/code-review` only as an extra finder) before reading Codex's. Every finding is
  graded BLOCKER / SHOULD / NIT and verified against the reviewed code
  before it is reported, agreed ones included; rejected ones get one
  rebuttal round; disputes are shown with both positions. Playbook, doc and
  config diffs get an extra prompted Codex pass; executable diffs get an
  operations pass; when `/dual-plan` hands over its approved plan, a
  plan-trace pass lists what the diff does that the plan does not say, and
  the reverse. The report ends with a ready-to-paste "waived findings"
  block. Every finding is tagged `[both]`, `[claude]`, `[codex]`, or
  `[disputed]`.
- **`/tri-review`**: the same steps with a **third independent reviewer**,
  Gemini, through Google's Antigravity CLI (`agy`). Agreement sets the
  order, never the truth: findings all three raised are checked like any
  other. Tags:
  `[all]`, `[claude+codex]`, `[claude+gemini]`, `[codex+gemini]`,
  `[claude]`, `[codex]`, `[gemini]`, `[disputed]`.
- **`/tri-plan`**: `/dual-plan` with a **second independent critic**:
  Claude drafts the plan, Codex and Gemini critique it **in parallel**, and
  the revise loop runs until *both* sign off SOUND and AUTHORIZE (same
  3-round cap).
  Points both critics raise on their own are very likely real, and every
  point is still checked against the code before the plan changes. Closes with `/tri-review` on the finished diff.
  Each critic runs **two separate lenses**, *is this correct?* and *would
  you authorize this to run?*, because reviewers who share one prompt
  share its blind spots, however many of them there are. The plan opens
  with a **claims table** (every API, flag and credential path it relies on, and
  how that was checked, read-only), which Lens A re-checks row by row
  rather than trusting. Every point is numbered and graded BLOCKER /
  SHOULD / NIT by the critic that raised it; every round re-reads the
  whole plan; and any change no critic has seen is shown to you as
  `UNREVIEWED`, never as signed off.

### On decisions and facts

- **`/tri-decide`**: for architecture and technology decisions rather than
  code. All three models propose an approach **blind** (none sees the
  others), each argues the strongest case *against its own* recommendation,
  then they cross-examine the alternatives **anonymized** so nobody defers
  to a name. The inversion that matters: unlike a code review, **agreement
  here is not signal**: three models trained on overlapping corpora share
  the same conventional wisdom, so convergence gets challenged as an
  unexamined default and *divergence* becomes the product. Output is a
  decision record: the options, what each bets on, the cruxes (with the
  cheap ones actually verified), a recommendation that discloses which
  option Claude authored, and a revisit trigger. It declines to run on reversible
  decisions, and it never decides for you.
- **`/tri-strategy`**: the business sibling of `/tri-decide`, for pricing,
  packaging, market focus, GTM motion. Two things change, because the other
  models **cannot see your business**: you assemble an **evidence pack**
  (real numbers, inline, dated and sourced, because they can't open your
  dashboards), and each model argues an **assigned lens** (unit economics,
  competitive positioning, or execution capacity), because with no ground
  truth to check against, three generalists just triple the same prior while three lenses
  surface the actual trade-off. Every leg is forbidden from inventing a
  figure: anything missing is named a MISSING FACT and resolved with live
  tools, since fabricated benchmarks are the failure mode nothing else here
  would catch. Output is a strategy memo with months-to-unwind, who bears
  the cost, the cruxes, and a revisit trigger.
- **`/tri-research`**: the **evidence layer** the others assume. The obvious
  design (three models research the same question, then merge three
  reports) is the one to avoid: they hit the same search results, and merging prose is
  where an unsourced number survives. Instead: Claude researches and writes a
  **claim ledger** (one row per load-bearing fact, with the literal string, the
  URL, and the date), then Codex and Gemini **check every source and try to
  break it**: CONFIRMED / CORRECTED / UNVERIFIABLE per row, plus what the
  ledger is missing. Here, unlike `/tri-decide`, **agreement is signal**: a
  claim has ground truth. But **majority is not truth**: on a live test all
  three read the same pricing page and two returned the same number for
  *different billing terms*, so a merge that counted agreement would have
  shipped a confidently wrong price. Disputes are settled by re-reading the
  source, never by vote. (Codex opens the live pages; Gemini, which has no
  page fetch, audits the saved copies and searches for contradictions.) Output is one ledger where every row carries a status
  (confirmed-by-N, corrected, disputed, unverified, unsourced,
  single-source), which is exactly what `/tri-strategy` wants as its evidence pack.

## Why this exists

Every AI coding agent has the same failure mode: **it reviews its own work
with the same blind spots it wrote it with.** A model that misread your
codebase while planning will misread it the same way while reviewing, and
it will sound just as confident both times. Self-testing is not review. We
learned this the hard way: changes that passed the authoring model's own
checks still shipped with real bugs that only an independent reviewer
caught.

The cheapest genuinely independent reviewer available is **a frontier model
from a different lab**. Claude and Codex are trained on different data with
different methods; they make *different* mistakes. That difference is the
product:

- **Agreement is signal, when there is a ground truth.** Two unrelated
  models flagging the same line is almost always a real bug; two re-fetching
  a page and quoting the same string is almost always the real number.
  Triage those first. This is what `/dual-review`, `/tri-review` and
  `/tri-research` are built on.
- **Agreement is *not* signal when there isn't one.** On a design or
  strategy question there is nothing to check against, and three models
  trained on overlapping corpora will happily converge on the same
  conventional wisdom: that is one opinion sampled three times, not three
  confirmations. So `/tri-decide` and `/tri-strategy` deliberately invert
  the rule: convergence gets challenged as an unexamined default, and
  divergence is the product.
- **Disagreement is a map.** Findings only one model raises tell you exactly
  where human judgment is needed, instead of drowning you in one model's
  confident guesses.
- **Adversarial rules prevent rubber-stamping.** Every cross-model finding
  must be verified against the actual code before it reaches you; rejected
  findings get a concede-or-defend round; unresolved disputes surface to you
  with both positions rather than being papered over. Neither model gets to
  hallucinate unchallenged, and neither gets to wave the other through.

The result: fewer bugs reach your main branch, and the review you read is
pre-triaged by confidence instead of being one long unweighted list.

## What it actually looks like

> Commands are written unnamespaced below (`/tri-review`). That is the
> plain-copy form. If you installed the **plugin**, which is the recommended
> route, prefix everything with `crosscheck:` (`/crosscheck:tri-review`). See
> [Install](#install).

### `/tri-review` before a merge

You type `/tri-review`. Claude scopes the diff, launches Codex and Gemini in
parallel, reviews it itself, then merges. Findings arrive tagged by who found
them. This is abridged real output from the review of this repo's own v2.4.0
commit:

```
[codex+gemini] tri-research/SKILL.md, `codex exec -` treats stdin as its
               ENTIRE prompt. This pipes the bare ledger, so the audit brief
               never reaches Codex; it will summarise the table instead of
               auditing it.

[codex]        tri-research/SKILL.md, `-s read-only` is a write boundary, not
               a confidentiality one. With web search on and MCP servers
               configured, an injected page can put looked-up data into a
               search query. CONFIRMED against the config.

[claude]       tri-research/SKILL.md, the worked example is overstated: one
               leg's answer was true-but-partial, not wrong.
```

Read the top tag first. `[codex+gemini]` means two models that never saw each
other's output landed on the same line; that is the finding to fix before you
read anything else. Single-model findings sit below it, already verified
against the code; anything that survived a concede-or-defend round without
resolving arrives as `[disputed]`, with both positions, for you to rule on.

That run also produced two findings that did *not* make the report: Gemini
claimed a CLI subcommand did not exist, was shown the terminal transcript on
the rebuttal round, and conceded. Refuted findings are dropped rather than
padded into the list.

### `/tri-research` before you quote a number

You type `/tri-research what does Buffer actually charge per channel?` Claude
fetches and writes a ledger; Codex and Gemini check every row. The output is
the ledger, marked up:

```
| ID | Claim                        | Value           | Source (literal string)              | Status         |
|----|------------------------------|-----------------|--------------------------------------|----------------|
| R1 | Essentials, monthly billing  | ~~$5~~ → $6/mo  | buffer.com/pricing "$6 / month …"    | CORRECTED      |
| R2 | Essentials, annual billing   | $5/mo ($60/yr)  | buffer.com/pricing "billed annually" | CONFIRMED-BY-2 |
```

R1 is the whole point. Claude's own fetch put **$5** in the ledger as the
monthly rate, and Codex's answer led with **$5** too, correctly, for the
*annual* term. The same token, two different questions, and only one leg
surfaced both. Agreement on the number would have shipped the wrong monthly
price; re-reading the page caught it. That is why disputes here are settled by
the source and never by vote.

### A full pass on something that matters

The skills chain. A realistic sequence before a hard-to-reverse bet:

```
/tri-research   → a ledger of verified facts   (kills the wrong numbers early)
/tri-strategy   → a memo arguing three lenses over that ledger
/tri-plan       → an implementation plan two rival critics signed off
/tri-review     → the diff, reviewed by three models before merge
```

Each step's output feeds the next: `/tri-research`'s ledger supplies the
numbers in `/tri-strategy`'s evidence pack (minimized first; the pack also
needs the scoped decision, constraints, success metric and asymmetry note). You do not need the whole chain; most work
needs one link of it.

## When *not* to use these

These skills are deliberately expensive: several model calls, minutes of
wall-clock, and your own attention on the merged report. Skip them when:

- **The decision is reversible.** `/tri-decide` and `/tri-strategy` both open
  by refusing two-way doors. If you can swap it back in a day, just pick one
  and move; an experiment answers in two weeks what deliberation cannot
  answer at all.
- **The change is trivial.** A rename, a copy tweak, a dependency bump. One
  reviewer is enough; three is theatre.
- **You only need one fact from one authoritative source.** Fetch it. That is
  `/tri-research`'s own step-0 gate, and it turns the skill away more often
  than it runs it.
- **You have not written the constraints down.** Every one of these skills is
  mostly as good as its brief. Three models handed a vague question produce
  three blog posts, quickly.

## What leaves your machine

Every `dual` run sends your work to OpenAI. Every `tri` run sends it to OpenAI
and Google. Know what that is before
you point these skills at something sensitive.

- **Everything a leg reads goes to its vendor**: the diff, the plan, the
  brief, the evidence pack, and any repo file a critic opens for context
  go to OpenAI (Codex) and Google (Gemini) under your accounts' terms. A
  `/tri-strategy` evidence pack can carry revenue figures and verbatim
  customer quotes, so the skill shows you the exact list and waits for a yes
  before it sends anything.
  `/tri-research` never sends first-party rows to a web-enabled auditor
  for this reason.
- **The sandboxes stop writes, not every read.** Codex can still read any
  file your user account can. The prompts forbid credential stores; that is a
  sign, not a wall, and Codex's built-in review takes no prompt at all, so it
  never sees it. Gemini runs under session rules that do block the common
  credential stores, env and key files, commands and writes.
  Keep secrets out of the repo tree either way. Every outgoing file is
  scanned for known secret shapes first, printing only where a hit is, never
  what it is, and a scan that cannot run stops the skill. A review of
  uncommitted work lists your untracked files, and asks before reading any
  with a secret-looking name.
- **Local copies pile up.** The Codex legs pass `--ephemeral`, so Codex
  keeps no session file. `agy` has no equivalent flag: every Gemini leg is
  saved under `~/.gemini/antigravity-cli/conversations/`, which reached
  1.9 GB on one machine and 868 MB again three weeks after a purge. Keep
  that directory at mode 700, and clear old ones with
  `agy conversations clean --older-than <age>` (try `--dry-run` first).
- **Your connected tools stay home.** Codex runs without your config, apps,
  plugins or hooks, and without web search except in `/tri-research`, where it
  gets the web but no shell. Subagents are off too, except in its built-in
  review, which rejects that switch. Gemini does not start while an MCP server
  is on in `agy`, unless you accept it. Your own settings files are never changed.
- **Paused plans and the run log are opt-in.** A plan run that pauses (a
  quota reset, an owner answer) copies only the plan, its points ledger and
  a state line to a private directory you name, outside every repo, and
  deletes it when the run ends. The run log of counts is written only to a
  file you name; no skill creates one or asks every run.

## Prerequisites

1. **Claude Code** (CLI, desktop, or IDE extension), with Opus 5.6.
2. **OpenAI Codex CLI**, signed in (`codex login` or the desktop app). Tested
   on 0.179; older versions lack flags the launcher needs.
3. **Google Antigravity CLI** (`agy`), for the five `tri-*` skills only,
   signed in by running `agy` once in a terminal. Tested on 1.6. If your plan
   does not list Carbon or Neon, pick Helium.
4. `bash`, `git` and `python3`.

**Check your setup in a few seconds.** It sends no prompt and uses no quota:

```bash
git clone https://github.com/SameerKhan/model-crosscheck
bash model-crosscheck/plugins/crosscheck/crosscheck-shared/bin/preflight.sh codex=gpt-6.3-astra:high gemini=gemini-4-neon-high
```

(For the `dual-*` skills only, leave out the `gemini=` part.)

**macOS and Linux** are supported. **On Windows, use WSL**: the safety steps
are bash scripts, and native PowerShell is not supported since 3.0.

## Install

Pick ONE of the two options. Installing both registers duplicate skill
names, and the stale copy can shadow the auto-updating plugin.

**Option A, as a plugin (recommended):** in Claude Code, run

```
/plugin marketplace add SameerKhan/model-crosscheck
/plugin install crosscheck@model-crosscheck
```

Plugin-installed skills are namespaced: invoke them as `/crosscheck:dual-plan`,
`/crosscheck:dual-review`, `/crosscheck:tri-plan`, `/crosscheck:tri-review`,
`/crosscheck:tri-decide`, `/crosscheck:tri-strategy`, and
`/crosscheck:tri-research`. (If they don't show
up immediately, restart Claude Code.)

**Option B, plain copy** (skills appear unnamespaced as `/dual-plan`,
`/dual-review`, `/tri-plan`, `/tri-review`, `/tri-decide`,
`/tri-strategy`, and `/tri-research`):

```bash
[ -d model-crosscheck ] || git clone https://github.com/SameerKhan/model-crosscheck
git -C model-crosscheck pull --ff-only &&
mkdir -p ~/.claude/skills && rm -rf ~/.claude/crosscheck-shared.new &&
cp -r model-crosscheck/plugins/crosscheck/skills/* ~/.claude/skills/ &&
cp -r model-crosscheck/plugins/crosscheck/crosscheck-shared ~/.claude/crosscheck-shared.new &&
rm -rf ~/.claude/crosscheck-shared &&
mv ~/.claude/crosscheck-shared.new ~/.claude/crosscheck-shared
```

(The old shared folder is replaced only after the new one is copied, so an
update cannot leave old files mixed with new.)

**Copy `crosscheck-shared/` too, and keep the layout.** What every skill
shares (model choices, scripts, rules, prompt templates) lives in `plugins/crosscheck/crosscheck-shared/`, and each
skill reads it at `<its own directory>/../../crosscheck-shared/`. With the skills in
`~/.claude/skills/<skill>/`, that is `~/.claude/crosscheck-shared/`. A skill that
cannot find the folder stops and says the install is incomplete. **Do not
install into a repo's own `.claude/`**: a branch could then change the checks
that review it, so the skills refuse to run from there. The plugin
install (option A) keeps this layout by itself.

Either way, you can also just say **"dual plan this feature"**,
**"tri plan this feature"**, **"dual review this branch"**,
**"tri review this branch"**, **"tri decide this"**, **"tri strategy
this"**, or **"tri research this"** in Claude Code, no slash command needed.

## Not on Claude Code? (Cursor, Antigravity, etc.)

- **Easiest:** install the Claude Code CLI and run it in your IDE's terminal.
- **Adapt:** the skills are plain-markdown playbooks over a folder of bash
  scripts. Any agent that can run shell commands can follow them, if you keep
  `skills/` and `crosscheck-shared/` side by side.

## Tips learned the hard way

These are built into the scripts now. They are here for anyone wiring up
their own.

- **Close Codex's stdin.** `codex exec` waits for stdin to end before it
  starts, even with the prompt as an argument. Run in the background with
  stdin open, it hangs at 0% CPU. One review sat like that for six hours.
- **`--ignore-user-config` is not isolation.** It skips your MCP servers but
  leaves connected apps, plugins, hooks, subagents and web search on. Each
  needs its own switch; see
  [`leg.sh`](plugins/crosscheck/crosscheck-shared/bin/leg.sh).
- **Never let a scan fail open.** Ours printed CLEAN when its pattern file was
  missing. Test that a check can say no.
- **Demand a read receipt.** A model handed a file path can return a fluent
  "CLEAN" without opening the file. Make it open with a line only a real read
  can produce, and check that line by script.
- **Require a last line too.** A reply cut off halfway reads like a short
  clean one unless it must end with a verdict.
- **Pin every seat, Claude's included.** It checks the others' findings and
  writes the merge, so it caps the whole run.
- **All Gemini models share one quota.** Switching model does not help when it
  runs out.
- **Review commits from a clean checkout.** In your working folder a reviewer
  also reads the edits you have not committed.
- **Never let both models write to the same working tree.** One drives, the
  other critiques. The optional co-coder mode in `/dual-plan` uses an
  isolated `git worktree` for exactly this reason, and critique/review runs
  always pass an explicit sandbox flag (`-s read-only` for Codex,
  `--sandbox` for Gemini) rather than trusting the user's defaults. The
  diff under review is untrusted input; prompt-level "don't run commands"
  text is not a boundary.
- **Keep a standing-risks list.** Some concerns are true of the whole
  toolchain (the sandboxes block writes, not reads; safety rules are prompt
  text), and an operations pass will raise them on every run.
  `plugins/crosscheck/skills/tri-review/standing-risks.example.md` is a
  starter (installed as a plugin, it is under
  `~/.claude/plugins/cache/model-crosscheck/crosscheck/<version>/skills/tri-review/`):
  copy it out, edit it, and name its path in your CLAUDE.md. Matching findings are then reported
  by reference, and only "made worse by this change" makes one a blocker.
- **Run a whole-repo walkthrough now and then, outside any review.** Ask
  Codex and Gemini to walk every skill or runbook as an agent executing it
  literally. Diff review cannot see a bug that sits in lines no change
  touches: one such pass over this repo found prompt plumbing broken in two
  skills that several diff reviews had no way to reach.
- **Cap the argument loops** (3 rounds for plans, 1 rebuttal for reviews).
  Two LLMs will trade nits forever if you let them.
- **Keep an `AGENTS.md` in your repos** (Codex reads it automatically). A
  copy of your CLAUDE.md works, both models should see the same ground
  rules.
- macOS Codex desktop app: if you symlink `codex` out of the app bundle,
  symlink its sibling `codex-code-mode-host` into the same directory too, or
  every run dies with "failed to spawn code-mode host". Check where `codex`
  actually points with `ls -l`, as of 2026-07 it lives in
  `/Applications/ChatGPT.app/Contents/Resources/`, not `Codex.app`.

## Renamed from dual-ai-skills

This repo was `SameerKhan/dual-ai-skills` until 2026-07-25. It shipped two
skills then; it ships seven now, five of them three-model, so "dual" described
the wrapper badly. `model-crosscheck` names the mechanism instead (independent
models cross-checking each other), which stays accurate at two models, three,
or more.

The identifiers moved with it, in v2.0.0:

| | before | now |
|---|---|---|
| marketplace | `dual-ai-skills` | `model-crosscheck` |
| plugin | `dual-ai` | `crosscheck` |
| install | `dual-ai@dual-ai-skills` | `crosscheck@model-crosscheck` |
| namespace | `/dual-ai:tri-review` | `/crosscheck:tri-review` |

**The existing skill names did not change**: `dual-plan`, `dual-review`,
`tri-plan`, `tri-review` (`tri-decide`, `tri-strategy` and `tri-research` were
added after the rename). "dual" and "tri" are wrong as an umbrella but exactly
right at the skill level, where they tell you how many models that particular
workflow runs. So `/crosscheck:dual-plan` is not a typo: a two-model plan
inside the crosscheck plugin.

### If you installed before 2026-07-25

**Your install is not orphaned, but one thing does change.** Refresh first:

```
/plugin marketplace update dual-ai-skills
```

Claude Code then recognizes the rename: `/plugin list` marks the entry
*"Renamed to crosscheck"*, because this repo ships
`"renames": {"dual-ai": "crosscheck"}`. Two consequences, both verified
against Claude Code 2.1.215:

- **The plugin now answers to `crosscheck`, not `dual-ai`.** After the
  refresh, `crosscheck@…` resolves and `dual-ai@…` does not.
- **Your marketplace keeps its old registration key.** Claude Code does not
  re-key a marketplace when the manifest's `name` changes, so yours stays
  `dual-ai-skills` and the plugin is addressed as `crosscheck@dual-ai-skills`.
  (That is the *marketplace* key that's old, not the plugin name.)

**What actually breaks: the skill namespace.** Skills move from `/dual-ai:*`
to `/crosscheck:*`. Saved prompts, docs, or scripts that say
`/dual-ai:tri-review` must be updated to `/crosscheck:tri-review` by hand. No
mechanism can rewrite those for you.

**Optional, purely cosmetic:** if you want the marketplace to show up under
its new name too:

```
/plugin marketplace remove dual-ai-skills
/plugin marketplace add SameerKhan/model-crosscheck
/plugin install crosscheck@model-crosscheck
```

This step is manual because the `renames` map migrates a *plugin* name within a
marketplace; it cannot migrate a *marketplace* id.

**If your organization pins marketplace sources in managed settings** (via
`strictKnownMarketplaces` or `extraKnownMarketplaces`), note that those
allowlists match on the *source*, not the marketplace name: a marketplace
registered from a source that isn't allowlisted is ignored. Existing
registrations continue to work through the redirect, but before anyone adds
the marketplace fresh, an administrator should allowlist the new source:

```
SameerKhan/model-crosscheck
```

The old source (`SameerKhan/dual-ai-skills`) also still resolves via redirect,
so it can be kept alongside the new one during a transition.

## Versions

See [CHANGELOG.md](CHANGELOG.md). The plugin version lives in
`plugins/crosscheck/.claude-plugin/plugin.json`; `/plugin marketplace update
model-crosscheck` pulls the newest.

## License

MIT
