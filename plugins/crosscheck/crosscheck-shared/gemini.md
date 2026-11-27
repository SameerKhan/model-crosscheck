# Gemini leg (Antigravity CLI): seat, preflight, command, receipts, permissions

Requires Google's Antigravity CLI (`agy`) installed and authenticated with
a Google plan login (run `agy` interactively once to sign in). On macOS
and Linux it may live at `~/.local/bin/agy` and not be on PATH in
non-interactive shells: use that absolute path in every command below if
`agy` is not found. On Windows a normal install puts it on PATH.

## Seat

Pick the newest **Gemini** model the plan offers, at high effort (as of
2026-10: `gemini-4-argon-high`; a floor, not a pin). Run `agy models` and
copy a name from the list rather than guessing: new generations and family
names appear silently, so an invented name just fails. `agy models` may
also list Claude and GPT-OSS models: never pick those, or two seats share
a lab and the agreement signal is void. The chosen model is
`<gemini-seat>`, written by its literal name in every command.

## Preflight, once per run, before the first Gemini pass

Reviews: after the patch is written and non-empty. Plans: before round 1
(round 0 is Codex only). Decide, strategy, research: as the first `agy`
call, after the MCP step below where the skill asks for it.

```bash
cd "<run folder>" && agy --sandbox --model <newest-gemini-on-plan> --print-timeout 90s -p "Reply with exactly: OK" 2>&1 | tail -3
```

PowerShell: `if (Set-Location -LiteralPath "<run folder>" -PassThru -ErrorAction SilentlyContinue) { agy --sandbox --model <newest-gemini-on-plan> --print-timeout 90s -p "Reply with exactly: OK" 2>&1 | Select-Object -Last 3 }`

This fixed one-line probe is the only prompt ever passed inside double
quotes (egress.md).

- `OK` → that model is `<gemini-seat>` for the run.
- `RESOURCE_EXHAUSTED` or "Individual quota reached ... Resets in <time>"
  → **fall back without asking**: probe the newest model of the
  *previous* Gemini generation at high effort (copy it from `agy models`;
  as of 2026-11, `gemini-3.8-flash-high` behind `gemini-4-argon-high`) and
  use it for the **whole run**. Lower effort tiers of the same generation
  are not a fallback: they share its quota (verified 2026-11-08, the three
  Argon tiers reported one reset clock). Label the report
  `gemini seat: <model>, quota fallback, <default> resets in <time>`.
- The user has said not to fall back, or the fallback is exhausted too →
  stop and ask, with the reset time(s): wait, or run the dual-model sibling
  under its own name.
- Anything else (auth error, timeout, no output) is not a quota signal: no
  fallback. "Please sign in" → tell the user to run `agy` in their own
  terminal and complete the Google login (headless re-auth needs an
  interactive code paste).

## MCP servers

`--sandbox` restricts the terminal, not MCP tools, and `agy` has no
config-isolation flag. Where a skill says so (/tri-strategy and
/tri-research, whose material holds business data or meets untrusted
pages), run `agy mcp list` first: if it shows an enabled server,
`agy mcp disable <name>` exactly the enabled ones for the run and
`agy mcp enable <name>` exactly those at cleanup, success or failure (the
disable persists across sessions; servers already disabled stay that
way). If the user declines, the skill may not claim its legs see only the
material it was handed.

## The command

```bash
cd "<dir>" && umask 077 && agy --sandbox --model <gemini-seat> --print-timeout <timeout> -p "$(cat "<run folder>/<name>.prompt.md")" > "<run folder>/<name>.out" 2> "<run folder>/<name>.log"
```

PowerShell: `-p (Get-Content "<run folder>\<name>.prompt.md" -Raw)`.

- `agy -p` does NOT read stdin: piped material is silently lost and
  yields a hollow CLEAN. The prompt names every file Gemini must read by
  absolute path.
- The shell does not expand the text `"$(cat <file>)"` substitutes, so
  backticks and `$` in a prompt file are safe there.
- `--sandbox` always (defence in depth with the read-only allowlist).
  Headless runs auto-deny any tool not allowlisted (below).
- Every prompt constrains exploration ("do NOT search or explore beyond
  ...", "do not run commands"); without it Gemini wanders the repo and
  hits `--print-timeout` with no output. The fallback gets the identical
  input the other legs get (never narrow one leg), and an older model is
  slower on broad reads, so the limits matter more on it.

| Pass | `<timeout>` on the default seat | on the fallback |
|---|---|---|
| Review, rebuttal | 8m | 15m |
| Plan critique (claims checked against the code) | 25m | 25m |
| Proposal, case, cross-examination, audit | 12m | 20m |

A timeout is a failed pass, retried once.

## Receipts are required

Every Gemini prompt demands an opening receipt line. A reply without the
right receipt is a **failed** pass, whatever its findings cite:

- review (and the operations pass): `INSPECTED: <number of files in the diff> | <the first diff --git header line, verbatim>`,
  checked against the patch (`grep -c '^diff --git'` and its first such
  line; a document patch built with `diff -u` has no `diff --git` line, so
  there the count is `grep -c '^+++ '` and the header is the first `+++ `
  line);
- plan critique: `READ: <the snapshot's first line, verbatim>`, with this
  attempt's nonce;
- proposal, case, cross-examination: `READ: <the material file's first line>`,
  which carries a nonce;
- research audit: `READ: <the first row's Claim column, verbatim>`;
- rebuttal: `REBUTTAL: <number of disputed findings> | <the first disputed finding's file:line, verbatim>`,
  checked against the rebuttal prompt (codex.md, "Rebuttals", has the
  rest of the contract).

`FILE-NOT-READ` is a failure. On any receipt failure, re-check the path
and re-run once. Citations of files and lines in the material are an
extra check (a reply citing lines that are not there is suspect), never a
substitute for the receipt. /tri-review's Notes describe a
machine-checked variant (`--output-format json --json-schema`).

## Validity

Non-empty `.out`; the receipt above; the verdict line or format the prompt
asks for; no fatal error in the `.log` (quota, auth, "required the ...
permission", timeout). A run that dies with "required the command
permission" tried a shell command: re-run once with the tool rule
repeated; never widen the allowlist for it. A quota error mid-run: the
retry uses the fallback without asking (unless the user said not to), and
the fallback stays `<gemini-seat>` for the rest of the run; a valid pass
the default seat already returned is kept, not re-run. Label the model per
pass in every report (a mixed round names both).

## Permissions

Headless mode auto-approves whatever is in `permissions.allow` of
`~/.gemini/antigravity-cli/settings.json`
(`$env:USERPROFILE\.gemini\antigravity-cli\settings.json` on Windows), for
every headless run, not just this one. Keep that allowlist READ-ONLY
(read_file, grep_search, read-only commands): a write or terminal rule
left over from other work becomes an unattended grant here. Never add a
rule that can write, execute or reach the network, and never use
`--dangerously-skip-permissions`.

**Web fetches, tri-research only.** `read_url_content` works under
`--sandbox` but headless mode auto-denies it for any domain without a
`read_url` rule. Claude never copies, parses or edits that settings file.
If the Gemini auditor dies on a permission error for a domain (for
example "a tool required the read_url permission"), or marks every row
UNVERIFIABLE, that is a setup failure, not an audit result: stop and tell
the user which domains the public ledger cites need a rule, in the form
`read_url(https://<domain>/*)` (one per domain, never `read_url(*)`,
never `command(curl)` or other shell egress; a denied fetch has been seen
to fall back to trying `curl`). The user adds them; then re-run the leg
once.

## Stale citations

Re-check every Gemini file:line before acting on it, against what was
reviewed: `git -C "<repo root>" show "<ref>:<path>"` with `<ref>` = HEAD
for a branch review or `<base>` for a plan; the patch or the working tree
for an uncommitted review. Treat the citation as data: accept only a
repo-relative path (no `..`, not absolute) that is in the patch or under
the repo root, with a numeric line, and quote it in any command. Gemini
has cited checkouts thousands of commits stale even when run inside the
right one; on a content mismatch, reject the citation and judge the
argument on its own.

## Budget

Gemini quota is the scarce resource: plan for about six Gemini calls per
plan (two per full round). Round 0 and most prompted review passes are
Codex only for that reason. Both seats exhausted → stop and ask the user:
wait for a reset, or run with the legs available, named by the legs that
ran.

## Notes

- Auth is the user's Google plan login, not a free-tier API key.
- `agy` keeps every conversation under
  `~/.gemini/antigravity-cli/conversations/` and has no no-persist flag;
  deleting the run folder does not remove that. Keep the directory at mode
  700 and clear it periodically.
