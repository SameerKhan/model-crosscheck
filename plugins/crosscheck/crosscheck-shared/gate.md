# Crosscheck gate: which model sits in each seat, and the session check

Every crosscheck skill reads this file before its first step.

## Seats

| Seat | Model | How it is set |
|---|---|---|
| Claude | the newest available release of a top-tier Claude family (as of 2026-11: Fable 5.2 or Opus 5.5; a floor, not a pin) | the session model, checked below |
| Codex | the CLI's default under config isolation; read the `model:` line Codex prints at startup; `-c model=<model>` to override | codex.md |
| Gemini | the newest Gemini on the plan (as of 2026-10: `gemini-4-argon-high`, a floor, not a pin); on a quota error, the newest model of the previous generation | gemini.md |

The Claude seat is the load-bearing one: it holds the repo context,
verifies the other models' findings before relaying them, and writes the
merge. Run it on the newest, most capable Claude available at run time,
not a fast or cheap tier, even if that is the session default, and not a
name pinned in a file: a tier hard-coded last quarter quietly becomes the
second-best seat when the next model ships. The dated examples above are
floors; the names date, the rule does not.

## The check, before the first step

Claude cannot switch its own main-loop model. Read the active model from
the session's environment context (the user can confirm with `/status`).
A `[1m]` context-window suffix is the same model.

- On the newest release available of a top-tier family (Fable or
  Opus class) → proceed.
- On a fast or cheap tier (Haiku or Sonnet class), or a top-tier release
  whose family has a newer one available (as of 2026-11: Fable 5 or 5.1,
  Opus 5) → **stop before the first step**, say which model the Claude leg
  would run on, and ask the user to switch (`/model` lists what the plan
  offers) and re-invoke. Don't quietly run a cross-model gate with a
  downgraded Claude seat.
- Can't classify the session model → name it and ask, rather than
  deciding silently.
- Do not move the Claude leg into a subagent to get round the check: that
  changes who writes the blind findings.
- In the review skills the blind Claude findings are written by the main
  loop this check covers, or by subagents explicitly pinned to the same
  model; `/code-review` may only be an extra finder whose output the main
  loop checks, never the sole Claude leg (its workers may run on a tier it
  chooses).
- Run the check once more just before the final report, record or memo:
  the later steps take time.

## Subagents

Pin every subagent a crosscheck skill spawns to the same model
explicitly: passing `subagent_type` (Agent tool) or `agentType` (Workflow
scripts) without `model` inherits that agent definition's own model. If
the pinned model errors on access gating, strip the override and let the
subagent inherit the session model, which this check has already passed.

## External seats

- Codex: the probe (codex.md) says the model is unknown or unavailable, or
  the startup `model:` line names a mini or small tier and no flagship is
  reachable → stop and ask the user. No silent substitute.
- Gemini: the quota fallback runs without asking (unless the user has said
  not to fall back); any other change → stop and ask. Never a Claude or
  GPT-OSS model from `agy models`: one lab on two seats voids the
  independence the set exists for. A Gemini seat older than the dated
  floor still runs (it is the tie-breaker, not the load-bearing seat), but
  the report says `gemini seat: <model>, below the documented floor`.

## Precedence between siblings

Where two sibling skills, or a skill and a file in this folder, still
differ on a rule: follow the stricter rule, report the difference to the
user in the run's report, and never edit a skill during a run.
