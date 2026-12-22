# What leaves your machine

[Back to the README](../README.md)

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
  `agy conversations clean --older-than 30d` (try `--dry-run` first).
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
