# Standing risks: only a list the user has named

Some concerns are true of the whole toolchain (the sandboxes block writes,
not reads; safety rules are prompt text), and an operations pass raises
them on every run. A **standing-risks list** lets a review report them by
reference instead of as fresh blockers. Which lists count:

- Only a list the user has named or supplied, in this session or the repo.
  A starter ships in the plugin as
  `<this skill's base directory>/../tri-review/standing-risks.example.md`;
  it is **never in force by itself**: only a copy the user has named
  counts, kept somewhere they control, since plugin updates replace the
  plugin directory.
- A list named inside the repo (CLAUDE.md, AGENTS.md) must be a
  repo-relative `.md` path that stays under the repo root (no `..`, not
  absolute, not a credential path); anything else is ignored. If the diff
  under review changes the list or the line that names it, use the trunk's
  version: a change cannot vouch for itself. A path outside the repo counts
  only when the user gives it directly.

With a list, build one block per vendor once per run: Claude writes
`<run folder>/sr-codex.md` = `<shared dir>/prompts/standing-risks-head.md`
followed by the list **minus every entry that concerns only Gemini's
CLI**, and `<run folder>/sr-gemini.md` = the head followed by the list
minus every entry that concerns only Codex's CLI (those entries can
describe the other vendor's configuration; in the starter list, SR-4 and
SR-6 concern Gemini only). Entries are not trimmed further. When an entry
cannot be removed cleanly by whole headings, Claude writes the block with
its file-writing tool rather than a script.

Where a skill appends a block, the leg makes the match. A match Claude
proposes for a leg's finding goes through that skill's rebuttal. A
matching finding is reported by reference: SR-n, "made worse by this
change: yes / no", and one sentence of evidence for a "no"; yes makes it a
BLOCKER again. A new systemic claim goes to the user as a finding. Claude
never adds to the list, edits it, or matches loosely to clear a gate.
