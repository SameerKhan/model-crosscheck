# Models and options

This is the only file that names models. Every other file says
`<codex-model>`, `<codex-effort>` and `<gemini-seat>`, which mean the values
chosen here for this run. Checked against the vendors' own lists on
2026-12-22.

## Defaults

| Seat | Default |
|---|---|
| Claude, all seven skills | Opus 5.6 at effort `high` (not a menu option: gate.md checks it) |
| Codex, all seven skills | `gpt-6.3-astra` at effort `high` |
| Gemini, /tri-plan, /tri-decide, /tri-strategy | `gemini-4-carbon-high` (Google's strongest reasoning model) |
| Gemini, /tri-review, /tri-research | `gemini-4-neon-high` (frontier, faster, lighter on quota) |

The third Gemini choice, `helium`, is `gemini-helium-high`.

## The menu, once per run, before anything is sent

Run the preflight on the defaults first (run.md): it is free, and it shows
the Gemini quota left. Then ask once, with the agent's question tool, in one
call. /dual-plan and /dual-review ask only the first question. List the
skill's default first and mark it recommended.

1. **Which Codex reviewer?**
   - GPT-6.3 Astra, high: the most capable, the default
   - GPT-6.3 Astra, xhigh: deeper, slower, more quota
   - GPT-6.2 Sol, high: faster and cheaper
2. **Which Gemini reviewer?** (put the quota left in the question)
   - Gemini 4 Carbon, high: strongest reasoning, uses the most quota
   - Gemini 4 Neon, high: fast, lighter on quota
   - Gemini Helium, high: works on every Google plan
   - No Gemini this run: a two-model run, labelled as one

**Take the first of these that applies, and ask only if none does:**

1. A closing review, retry, confirming pass or resumed run keeps the choices
   of the run it belongs to.
2. What the user wrote when starting the skill.
3. A `Crosscheck options:` line in the user's own CLAUDE.md, then one in the
   repository's CLAUDE.md, then its AGENTS.md.
4. Nobody can answer (a headless run, a subagent, no question tool): the
   defaults.

A seat the choice does not mention takes its default. If the choice differs
from what the preflight checked, run the preflight again on it. Say the choices in one line before the first pass, and again in the report.

## Stating a choice up front

| Write | Meaning |
|---|---|
| `defaults` | the table above, no questions |
| `fast` | Codex `gpt-6.2-sol` high, Gemini `gemini-4-neon-high` |
| `deep` | Codex `gpt-6.3-astra` xhigh, Gemini `gemini-4-carbon-high` |
| `codex=astra`, `codex=astra:xhigh`, `codex=astra:max`, `codex=sol` | that Codex reviewer |
| `gemini=carbon`, `gemini=neon`, `gemini=helium`, `gemini=off` | that Gemini reviewer, always at `high` |

For example `/crosscheck:tri-review deep`, or in the user's own
`~/.claude/CLAUDE.md`: `Crosscheck options: codex=astra gemini=neon`.

- Match what was written against this table and use the ids in this file.
  Never paste the text itself into a command.
- A line in a repository's CLAUDE.md or AGENTS.md may pick models, but
  `gemini=off` counts only from the user directly: a repository cannot
  remove a reviewer from its own review. If the change under review edits
  that line, read it from the trunk.
- A model this file does not list is allowed only when the user names it in
  this session and the preflight finds that exact id. The Codex seat takes only `gpt-` models and the Gemini
  seat only `gemini-` models: one lab in two seats voids the independence
  these skills exist for.
- Never use the Codex effort `ultra`: it starts subagents of its own.

## What is never an option

The blind Claude leg, pinning, the secret scan, the sandbox and isolation
flags, the credential-store ban, receipts, checking every finding, both plan
lenses, the user's approvals, and honest labels. A user who wants less picks
a lighter skill (tiers.md), not a weaker run.

## When a model is gone

`preflight.sh` reads the live lists. `STOP` names what is available instead,
and for a retired Codex model its replacement: offer that to the user and go
on only with their choice. `WARN` with a retirement date: run, and put the
date in the report. Changing Gemini models does not help when its quota is
used up, because every Gemini model draws on the same limits.
