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
| rely on an outside fact | `/tri-research` | a ledger where every claim is re-fetched and status-marked |

Rule of thumb: **`dual` = Claude + Codex. `tri` = both plus Gemini.** More
models is not automatically better, see [When *not* to use
these](#when-not-to-use-these). The plugin's
`plugins/crosscheck/crosscheck-shared/tiers.md` is a one-table guide to which gate
fits which change (copy-only edits need no plan skill; data-shape, auth,
queue and deploy changes want `/tri-review`), picked before a run starts.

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
- **`/tri-review`**: same idea with a **third independent reviewer**:
  Claude, `codex exec review`, and Gemini (via Google's Antigravity CLI,
  `agy`) all review the same diff in parallel, Claude writing its own
  findings down (main loop or pinned subagents, `/code-review` only as an
  extra finder) before reading the others. Every finding is
  graded BLOCKER / SHOULD / NIT and verified against the reviewed code before
  it is reported, agreed ones included; agreement sets the order. Playbook,
  doc and config diffs get an extra prompted Codex pass that walks the
  changed files as an agent executing them literally. Tags:
  `[all]`, `[claude+codex]`, `[claude+gemini]`, `[codex+gemini]`,
  `[claude]`, `[codex]`, `[gemini]`, `[disputed]`.
- **`/tri-plan`**: `/dual-plan` with a **second independent critic**:
  Claude drafts the plan, Codex and Gemini critique it **in parallel**, and
  the revise loop runs until *both* sign off SOUND and AUTHORIZE (same
  3-round cap).
  Points both critics raise independently are treated as near-certain;
  single-critic points are verified against the code before the plan
  changes. Closes with `/tri-review` on the finished diff.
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
  URL, and the date), then Codex and Gemini **re-fetch every source and try to
  break it**: CONFIRMED / CORRECTED / UNVERIFIABLE per row, plus what the
  ledger is missing. Here, unlike `/tri-decide`, **agreement is signal**: a
  claim has ground truth. But **majority is not truth**: on a live test all
  three read the same pricing page and two returned the same number for
  *different billing terms*, so a merge that counted agreement would have
  shipped a confidently wrong price. Disputes are settled by re-reading the
  source, never by vote. Output is one ledger where every row carries a status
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
fetches and writes a ledger; Codex and Gemini re-fetch every row. The output is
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

Every run sends your work to two other vendors. Know what that is before
you point these skills at something sensitive.

- **Everything a leg reads goes to its vendor**: the diff, the plan, the
  brief, the evidence pack, and any repo file a critic opens for context
  go to OpenAI (Codex) and Google (Gemini) under your accounts' terms. A
  `/tri-strategy` evidence pack can carry revenue figures and verbatim
  customer quotes, so decide what goes in it with that in mind.
  `/tri-research` never sends first-party rows to a web-enabled auditor
  for this reason.
- **The sandboxes stop writes, not reads.** `-s read-only` and `--sandbox`
  keep a critic from changing anything, but it can still read any file
  your user account can, credential stores included. The prompts forbid
  those paths; that is a fence, not a wall. In one real run a Gemini
  critic told it "may read any file needed" opened `~/.claude.json` (that
  wording is now fixed). Keep secrets out of the repo tree. Every outgoing
  file (patch, plan snapshot, brief, pack, ledger) is scanned for known
  secret shapes before any leg starts, printing only file and line, never
  the value, and an uncommitted-scope review shows you the untracked-file
  list first.
- **Local copies pile up.** The Codex legs pass `--ephemeral`, so Codex
  keeps no session file. `agy` has no equivalent flag: every Gemini leg is
  saved under `~/.gemini/antigravity-cli/conversations/`, which reached
  1.9 GB on one machine and 868 MB again three weeks after a purge. Keep
  that directory at mode 700 and clear it periodically.
- **Your MCP servers stay home, on the Codex side.** The Codex legs run
  with `--ignore-user-config`, so databases, billing, or mail wired into
  `~/.codex/config.toml` never start next to untrusted input. Gemini has no
  such flag: `/tri-strategy` and `/tri-research` run `agy mcp list`,
  disable the servers that are enabled for the run (`agy mcp disable
  <name>`), and re-enable exactly those afterwards (`agy mcp enable
  <name>`); the disable persists across sessions.
- **Paused plans and the run log are opt-in.** A plan run that pauses (a
  quota reset, an owner answer) copies only the plan, its points ledger and
  a state line to a private directory you name, outside every repo, and
  deletes it when the run ends. The run log of counts is written only to a
  file you name; no skill creates one or asks every run.

## Prerequisites

1. **Claude Code** (CLI, desktop, or IDE extension), which runs the skills.
2. **OpenAI Codex CLI**: `codex` on your PATH, authenticated
   (`codex login` or via the Codex desktop app).
3. **Google Antigravity CLI** (`agy`), for every `tri-*` skill
   (`/tri-review`, `/tri-plan`, `/tri-decide`, `/tri-strategy`,
   `/tri-research`);
   authenticated with a Google plan login (run `agy` once interactively to
   sign in).

The first two are needed for the `dual-*` skills; the whole point is
independent vendors. The third is required by every `tri-*` skill, five of
the seven, where it is the tie-breaking third vendor.

**Verify the setup in ten seconds** before the first run. The skills stop
rather than run short-handed, so it is cheaper to find out now:

```bash
codex --version && { codex exec --help | grep -q -- --ignore-user-config \
  && echo "codex: config isolation supported" \
  || echo "codex: too old for config isolation, upgrade it"; }
agy models | grep -i gemini | head -1   # first Gemini listed; agy prints newest-first as of 2026-09
```

Every skill also checks the session's Claude model up front and stops if it
is a fast/cheap tier, see the *Pin all three models* tip below.

**Windows, macOS, and Linux are all supported.** The skills' command snippets
are written in bash/zsh, and each one carries a cross-platform table for the
handful of things PowerShell does differently. Most importantly,
PowerShell **reserves `<`**, so the `codex exec - < prompt.md` stdin form
errors and must become `Get-Content prompt.md | codex exec -`. Temp-file
creation (`mktemp` → `New-TemporaryFile`) and config paths (`~/.codex` →
`$env:USERPROFILE\.codex`) differ too. Everything else (every CLI flag, the
merge logic, the convergence rules) is identical on all three.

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
git clone https://github.com/SameerKhan/model-crosscheck
mkdir -p ~/.claude/skills
cp -r model-crosscheck/plugins/crosscheck/skills/* ~/.claude/skills/
cp -r model-crosscheck/plugins/crosscheck/crosscheck-shared ~/.claude/crosscheck-shared
```

Windows (PowerShell):

```powershell
git clone https://github.com/SameerKhan/model-crosscheck
New-Item -ItemType Directory -Force -Path "$env:USERPROFILE\.claude\skills"
Copy-Item -Recurse -Force model-crosscheck\plugins\crosscheck\skills\* "$env:USERPROFILE\.claude\skills\"
Copy-Item -Recurse -Force model-crosscheck\plugins\crosscheck\crosscheck-shared "$env:USERPROFILE\.claude\crosscheck-shared"
```

**Copy `crosscheck-shared/` too, and keep the layout.** The plumbing every skill
shares (model gate, run folder, Codex and Gemini commands, egress
rules, prompt templates) lives in `plugins/crosscheck/crosscheck-shared/`, and each
skill reads it at `<its own directory>/../../crosscheck-shared/`. With the skills in
`~/.claude/skills/<skill>/`, that is `~/.claude/crosscheck-shared/`; with them in a
repo's `.claude/skills/`, it is that repo's `.claude/crosscheck-shared/`. A skill that
cannot find the folder stops and says the install is incomplete. The plugin
install (option A) keeps this layout by itself.

Either way, you can also just say **"dual plan this feature"**,
**"tri plan this feature"**, **"dual review this branch"**,
**"tri review this branch"**, **"tri decide this"**, **"tri strategy
this"**, or **"tri research this"** in Claude Code, no slash command needed.

## Not on Claude Code? (Cursor, Antigravity, etc.)

The SKILL.md files are plain-markdown playbooks; there's no code in them.
Two options:

- **Easiest:** install the Claude Code CLI and run it inside your IDE's
  terminal. The skills work anywhere the CLI runs.
- **Adapt:** paste the SKILL.md contents into your agent's custom
  instructions / workflow mechanism. Any agent that can run shell commands
  can drive the `codex exec` half; the merge-and-verify rules are
  model-agnostic. (You can also invert it: have Codex or Gemini drive and
  use `claude -p` as the second reviewer.)

## Tips learned the hard way

- **Close Codex's stdin: `codex exec ... < /dev/null`.** `codex exec` waits
  for stdin to reach EOF before it starts, even when the prompt is an
  argument and even for `codex exec review`. Run from a background shell
  whose stdin stays open, it hangs forever at 0% CPU, printing only
  "Reading additional input from stdin...". A review leg once sat like that
  for six hours (codex-cli 0.146: 51 s with a pipe held open for 45 s, 5 s
  with `< /dev/null`). Every command in the skills now closes stdin or
  feeds it a prompt file.
- **Always force Codex's reasoning effort to `high`** for reviews
  (`-c model_reasoning_effort="high"`). Default/low effort produces
  confident-sounding but shallow reviews.
- **Pin all three models, including Claude's.** It's easy to pin `--model`
  for Gemini and `-c` for Codex and then leave the Claude seat on whatever
  the session happened to be running. Claude's seat is the load-bearing one:
  it holds the repo context, verifies the other models' findings, and
  writes the merge, so run it on the current release of a top-tier Claude family
  (as of 2026-11: Fable 5.2 or Opus 5.5). Treat "strongest" as
  a moving target, not a name to pin: a tier hard-coded last quarter quietly
  becomes the second-best seat when the next model ships. The same holds
  for the Gemini seat: the 3.7 example that stood in these files went stale
  within a month, so run `agy models` and take the newest Gemini it lists.
  Every skill checks the session model up front and stops rather than run
  a "triple review" with a downgraded Claude seat. `/code-review` does not
  necessarily inherit your session model (the official plugin command
  spawns its own finder agents on a tier it chooses), so the review skills
  write the blind Claude findings in the main loop or in subagents pinned
  to the session's model, and use `/code-review` only as an extra finder
  whose output the main loop checks.
- **Codex needs web search switched on explicitly, and `--search` is not the
  way to do it in `exec`.** The flag exists on the interactive TUI only;
  `codex exec --search` exits 2 with "unexpected argument". Use
  `-c tools.web_search=true`, which works alongside `-s read-only` because
  the tool is server-side, not shell egress. `/tri-research` depends on it.
- **Headless Gemini fetches only allowlisted URLs.** `agy` needs no flag to
  fetch, but in `-p` mode it auto-denies `read_url_content` for any domain
  not in `permissions.allow` of `~/.gemini/antigravity-cli/settings.json`,
  and the `/tri-research` auditor leg dies. The skills never edit that
  file: on a permission failure they stop and name the domains, and you add
  one `read_url(https://<domain>/*)` rule per domain yourself. Never
  allowlist `curl` or a shell to get round it: headless mode auto-approves
  whatever is on that list, for every later run.
- **Run the Codex leg config-isolated.** `-s read-only` sandboxes the
  shell, not MCP: if your `~/.codex/config.toml` wires MCP servers to a
  database, billing, or mail, every review boots that fleet while Codex
  parses an untrusted diff. The skills' commands therefore pass
  `--ephemeral --ignore-user-config`. Auth still works; the config's model
  pin does not, so add `-c model=...` if you want a specific model. Verified
  on codex-cli 0.146.
- **Demand a read receipt from every external leg.** A model handed a file
  path can return a fluent verdict without ever opening the file. A hollow
  "CLEAN" on a review is bad; a hollow "SOUND" on a plan converges the loop.
  Every prompt that hands a leg a file path (the Gemini legs of the
  `tri-*` skills) asks it to open with a line it can only produce by
  reading the file (the diff's file count and first header, or the plan's
  first line); `/tri-review` also ships a JSON schema so
  `agy --output-format json --json-schema` enforces it mechanically. Codex
  legs never get a path to lose: the `review` subcommand reads the repo
  itself, and plans and briefs are inlined into its stdin prompt.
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
- **Gemini's `agy -p` does not read stdin.** Piping a diff in silently loses
  it and yields a hollow "CLEAN". Write the diff to a file and name the
  absolute path in the prompt.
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
