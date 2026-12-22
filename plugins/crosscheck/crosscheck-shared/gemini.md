# Gemini leg

Needs Google's Antigravity CLI (`agy`), signed in once by running `agy` in a
terminal. Launch it only through `leg.sh` (run.md).

## What the script sets, and why

- `--sandbox`, and a settings file for this session only, which the CLI
  enforces: no commands, no writes, no MCP tools, and no reads of the known
  credential stores, `.env*` files, or this run's `out/` and `private/`.
  The user's own settings are never read or changed. The rules were tested
  live, except the MCP one, which is documented but was not.
- `search_web` cannot be turned off, so a Gemini leg can always send words to
  a search engine. Keep first-party rows out of its material whenever it
  also handles fetched pages (/tri-research does).
- Any other file the user's own settings let Gemini read stays readable.
- Gemini cannot open a web page: it has search, not fetch. Give it saved
  copies.

## Prompts

- Name every file it must read by absolute path, and pass each one outside
  `--dir` with `--read`.
- Hold it to those files ("do not search beyond"): without that it wanders
  until its time runs out.
- Give it the same material as the other legs, never a cut-down version.

## Receipts

Gemini has returned "CLEAN" for a diff it never opened, so every prompt
demands an opening line only a real read can produce: `INSPECTED: ...` for a
patch (`make-patch.sh` writes the expected line to `<patch>.receipt`),
`READ: <first line>` for a frozen file. A wrong or missing receipt is a
failed pass, however good the findings look.

## Citations

Check every Gemini file:line against what was reviewed before acting on it.
It has cited checkouts thousands of commits old while running in the right
one. Read the file in `<review root>` (or `<repo root>`) with the
file-reading tool; accept only a path inside it. If the content does not
match, reject the citation and judge the argument on its own.

## Quota

All Gemini models share one 5-hour and one weekly limit, so another model is
no fallback; Neon uses it more slowly than Carbon. A full tri-plan takes
about six Gemini passes. Round 0 and most prompted review passes are Codex
only for that reason. `agy` keeps every conversation: the user can clear old
ones with `agy conversations clean --older-than <age>` (`--dry-run` first).
