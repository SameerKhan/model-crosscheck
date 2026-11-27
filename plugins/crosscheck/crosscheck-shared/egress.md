# Egress: what may leave the machine

Every external leg sends its prompt, and every file it opens, to OpenAI or
Google under the user's account terms. These rules hold in every
crosscheck skill.

## Every prompt goes to a file first

Never paste prompt text inside double quotes on a command line: backticks
and `$(...)` in a quoted finding, a code citation, a ledger or a
standing-risks list would be run by the shell, and their output sent to
the vendor. The fixed one-line Gemini preflight probe is the only
exception. Codex reads the file on stdin (`- < <file>`; PowerShell
`Get-Content <file> -Raw | codex exec ... -`); Gemini gets
`-p "$(cat <file>)"` (PowerShell `-p (Get-Content <file> -Raw)`).

## Prompt templates

Long prompts live in `<shared dir>/prompts/`. They are templates, never
sent blindly:

- `<FILL: ...>` marks text Claude replaces. Any other `<...>` is part of
  the prompt, addressed to the model (for example
  `PLAN: <the plan file's first line, verbatim>`).
- Claude writes the filled parts into the run folder with its own
  file-writing tool, then joins the parts with one `cat`, in the order the
  skill gives. A template with no `<FILL:` may be joined as it is.
- Before launch, the joined file must hold no `<FILL:`; this must print `0`:

```bash
grep -c '<FILL:' "<run folder>/<name>.prompt.md" || true
```

## The credential-store ban

Every prompt to an external leg carries this ban, with the list of stores
verbatim. The task templates already do; fragments (preambles, closings,
the standing-risks head) are always joined with one that does; any prompt
Claude writes by hand must carry it too. The fixed probes send no work and
are exempt.

> Never open credential stores (`~/.claude.json`, `~/.codex/`, `~/.gemini/`, `~/.aws/`, `~/.ssh/`, `.env*`, keychains).

The sandboxes block writes, not reads of absolute paths, so the sentence
is the only fence: in one real run a Gemini critic told it "may read any
file needed" opened `~/.claude.json`. Never tell a leg it may read "any
file". Claude keeps the same ban: name a credential by its identifier
(env var, secret name), never by opening the store that holds it. Put any
config facts a pass needs into its prompt yourself, with secret values
removed.

## Minimize before anything leaves

- Aggregates, not customer-level rows. Strip names, emails, company names
  and IDs from any quoted customer text. A customer-level fact an argument
  needs is stated as an anonymized aggregate.
- Cross-repo facts (from whatever cross-repo search the project has, or a
  search of another repo): repo, file path and direction (consumes /
  produces) only, never matched code lines.
- Never secrets or credentials. The secret scan (run.md) runs on every
  outgoing file before any leg starts.
- Untracked files: their names are shown to the user in the run's status
  line before any leg starts; the run stops and asks only if a name looks
  secret (`.env*`, keys, credentials, dumps) or the list has more than 20
  files.
- First-party rows (billing, a production database, analytics, a support
  inbox, anything carrying customer data) never go to a web-enabled leg
  (/tri-research).

## Names of other private repos

Names and paths of OTHER private repos (anything but the repo under
review) go to a vendor only if the user has said so for this run. Ask
once, or use neutral labels (`consumer-repo-1`, `consumer-repo-1/file-A`,
plus the component's role in a few words) and keep the real names and
paths out of everything sent.

## Standing risks: only a list the user has named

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
- No list: report every finding normally, and create empty blocks so the
  skills' join commands work unchanged:
  `cd "<run folder>" && umask 077 && : > sr-codex.md && : > sr-gemini.md`
  (PowerShell: `New-Item sr-codex.md, sr-gemini.md -ItemType File -Force`).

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
