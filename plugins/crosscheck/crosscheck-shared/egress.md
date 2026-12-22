# Egress: what may leave the machine

Every external leg sends its prompt, and every file it opens, to OpenAI or
Google under the user's account terms. These rules hold in every
crosscheck skill.

## Every prompt goes to a file first

Never put prompt text on a command line: the shell runs backticks and
`$(...)` inside double quotes, in a quoted finding as much as anywhere, and
the output would go to the vendor. Prompts are files, and `leg.sh` reads them.

Long prompts are templates in `<shared dir>/prompts/`. `<FILL: ...>` marks
text Claude replaces; any other `<...>` is part of the prompt. Write each
filled part into the run folder with the file-writing tool, then join the
parts in the order the skill gives (run.md).

## The credential-store ban

Every prompt to an external leg carries this ban, with the list of stores
verbatim. The task templates already do; fragments (preambles, closings,
the standing-risks head) are always joined with one that does; any prompt
Claude writes by hand must carry it too.

> Never open credential stores (`~/.claude.json`, `~/.codex/`, `~/.gemini/`, `~/.aws/`, `~/.ssh/`, `.env*`, keychains).

For Codex the sentence is the only fence: its sandbox blocks writes, not
reads. Gemini's launch rules also block the known stores. In one real run a
Gemini critic told it "may read any file needed" opened `~/.claude.json`.
Never tell a leg it may read "any file". Claude keeps the same ban: name a credential by its identifier
(env var, secret name), never by opening the store that holds it. Put any
config facts a pass needs into its prompt yourself, with secret values
removed.

## Equal evidence: every model gets the same facts

A comparison is only fair when no model knows more than another. This covers
the evidence for a plan, a decision, a strategy or a review. Two things stay as
their own files say: `/tri-research` auditors get public claims only, and a
standing-risks entry about one vendor goes to that vendor alone.

- What one model gets, all get, word for word: Claude's own blind pass works
  from the same frozen file (and the same repository, where there is one).
- Something only Claude has seen, in a business system, a memory note or
  earlier in the session, is added for everyone before the file is frozen, or
  Claude leaves it out of its case. It is never used and kept quiet.
- What the user refuses to share is out for all three, Claude included. The file
  says that something was held back, what kind of thing, and why, without the
  value. It is not pulled or asked for again later in the run.
- A fact found later goes to everyone in the next round, marked as new. With no
  round left, the report marks it "seen by Claude only", and the
  recommendation may not rest on it alone.

Equal facts does not mean equal access. The outside models never get a login
or a live tool: text inside a customer message or a web page could tell them
to send data out. Claude fetches; they say what to fetch.

## Minimize before anything leaves

- Aggregates, not customer-level rows. Strip names, emails, company names
  and IDs from any quoted customer text. A customer-level fact an argument
  needs is stated as an anonymized aggregate.
- Cross-repo facts (from whatever cross-repo search the project has, or a
  search of another repo): repo, file path and direction (consumes /
  produces) only, never matched code lines.
- Never secrets or credentials. The secret scan (run.md) runs on every
  outgoing file before any leg starts.
- Untracked files: `make-patch.sh` lists their names before reading any of
  them, and stops for the user's yes when a name looks secret or there are
  more than 20. That yes is for samples such as `.env.example`; a real env or
  key file is taken out of the change instead, never sent. Show the user the list before any leg starts.
- Revenue, customer counts and quotes: only the exact figures and quotes the
  user approved for this run. A figure found later needs its own yes: show the
  new value and wait, or leave it out. Nobody to ask: no first-party figure,
  ratio or range leaves the machine.
- First-party rows (billing, a production database, analytics, a support
  inbox, anything carrying customer data) never go to a web-enabled leg
  (/tri-research). Gemini always has web search, so when figures or quotes go
  to it, say that in the question: a search could carry them.

## Names of other private repos

Names and paths of OTHER private repos (anything but the repo under
review) go to a vendor only if the user has said so for this run. Ask
once, or use neutral labels (`consumer-repo-1`, `consumer-repo-1/file-A`,
plus the component's role in a few words) and keep the real names and
paths out of everything sent.

## Standing risks

If the user has named a standing-risks list, read `standing-risks.md` and build
the two blocks it describes. If not, make them empty and go on:

```bash
umask 077 && : > "<run folder>/sr-codex.md" && : > "<run folder>/sr-gemini.md"
```
