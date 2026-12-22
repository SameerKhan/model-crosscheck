# Codex leg

Needs the OpenAI Codex CLI, signed in (`codex login` or the desktop app).
Launch it only through `leg.sh` (run.md).

## What the script sets, and why

- `--ignore-user-config --ephemeral -s read-only`: no MCP servers from the
  user's config, no saved session, no writes.
- `--disable apps --disable plugins --disable hooks`, no subagents, no web
  search. `--ignore-user-config` leaves all of these on: in a test, a
  reviewer could still see the user's connected code host and cloud drive.
  One gap: the built-in review rejects the switch for subagents.
- The sandbox blocks writes, not reads: the leg can open any file the user
  can. The prompts forbid credential stores; that is an instruction, not a
  wall. If a pass fails for want of network, report it; never launch Codex by
  hand with fewer flags.

## Modes

- **Built-in review:** `--review-base "<ref>"` or `--review-uncommitted`, in
  place of the prompt, receipt and verdict. It takes no prompt, so it never
  sees the credential-store ban, and it grades P0 to P3.
- **Prompted pass:** the default form. The prompt file holds the instructions
  and the material, because Codex takes it as its whole prompt.
- **Web auditor** (/tri-research): add `--web`. It gets web search and no
  shell, so a hostile page has no general way to make it open local files.
- **Co-coder** (/dual-plan): add `--write`. The launcher refuses anything but
  a git worktree inside the run folder.

## Validity

`leg.sh` checks that a reply exists, the CLI reported no error, the receipt
matches, and one allowed verdict ends the reply. For the built-in review,
Claude checks it holds findings or a clean result, not a provisional note.

## Rebuttals

One prompted pass from `review-rebuttal.md`. Write the expected receipt line,
`REBUTTAL: <number of findings> | <the first one's file:line>`, to a file for
`--receipt-file`, with `--verdict DONE`. Each finding must be answered under
its own heading that quotes its file:line. A bare CONCEDE is a failed pass.
If the retry fails too, the finding is `[disputed]`, "rebuttal failed", with
Claude's evidence; it is never dropped. Gemini follows the same rules.

## Trouble

- Silence is normal: Codex thinks for minutes with nothing new in its log.
- "failed to spawn code-mode host" on macOS: `codex` is a symlink into the
  desktop app, and `codex-code-mode-host` must be linked beside it.
- "at capacity": wait a minute, then use the one retry.
- Codex reads `AGENTS.md`. A repo with only a CLAUDE.md is worth giving an
  `AGENTS.md` copy, so both models see the same ground rules.
