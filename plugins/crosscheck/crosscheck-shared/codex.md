# Codex leg: probe, commands, validity, time, rebuttals

Requires the OpenAI Codex CLI (`codex`) installed and authenticated
(`codex login` or the Codex desktop app). Each command below is one shell
call with every placeholder written literally (run.md); the PowerShell
forms are in run.md's table.

## Model

Under config isolation (`--ignore-user-config`) the model pin in
`~/.codex/config.toml` does **not** apply: the CLI's built-in default runs
unless you pass `-c model=<model>`. Codex prints `model: <name>` in its
startup header on every run (in the `.log` below). Read it off the probe:
if it is a mini or small tier, add `-c model=<your flagship>` after
`-c model_reasoning_effort="high"` in every Codex command of the run (the
default tracks the CLI release, not your choice). Effort `high` on a small
model still yields a shallow reviewer, and the merge would then treat
"Codex found nothing" as an independent signal. Never edit the user's
global config; use `-c` overrides only. Always force effort `high`: a low
default is too weak for review.

## Fixed flags, never dropped

`--ephemeral --ignore-user-config -s read-only -c model_reasoning_effort="high"`
on every call, and a closed stdin (`< /dev/null`, or `- < <prompt file>`).

- `-s read-only` sandboxes the shell, not MCP. `--ignore-user-config`
  keeps any MCP servers wired in `~/.codex/config.toml` (databases,
  billing, mail) from booting next to untrusted input; auth still works.
  `--ephemeral` keeps the input out of persisted session files.
- `-s read-only` blocks writes, not reads of absolute paths. A review needs
  no shell network (model calls go through the CLI itself): if a leg fails
  for want of it, report it; never widen or disable the sandbox.
- Only the co-coder (/dual-plan, when the user asks) uses
  `--sandbox workspace-write`, and only in a worktree. `--full-auto` no
  longer exists (absent on codex-cli 0.146).

## Probe, once per run, before the first Codex pass

```bash
cd "<run folder>" && umask 077 && codex exec --ephemeral --ignore-user-config --skip-git-repo-check -s read-only -c model_reasoning_effort="high" -o "<run folder>/codex-probe.out" - < "<shared dir>/prompts/probe.md" > "<run folder>/codex-probe.log" 2>&1; cat "<run folder>/codex-probe.out"; grep -m1 'model:' "<run folder>/codex-probe.log"; tail -5 "<run folder>/codex-probe.log"
```

- `OK` and a flagship `model:` line → proceed.
- A mini or small `model:` line → add `-c model=<flagship>` (Model,
  above) and probe again.
- Unknown, missing or unavailable model → stop and ask the user (gate.md).
  No silent substitute.
- Auth or login error → tell the user to re-login (app or `codex login`);
  never fix auth yourself.
- "failed to spawn code-mode host" → the helper symlink is missing (Notes).
- "at capacity" (exit 0, no `-o` file) → probe once more after a minute;
  still at capacity → stop and ask.

## One command per mode

The reply goes to `-o`; stdout and stderr go to the `.log` beside it, so
nothing prints to the background task.

**Built-in review** (review skills; takes no prompt; grades P0 to P3):

```bash
cd "<repo root>" && umask 077 && codex exec --ephemeral --ignore-user-config -s read-only review --base "origin/<trunk>" -c model_reasoning_effort="high" -o "<run folder>/codex.out" < /dev/null > "<run folder>/codex.log" 2>&1
```

Uncommitted scope: `review --uncommitted` in place of
`review --base "origin/<trunk>"`, same flags and redirects. `review`
accepts a custom prompt only without `--base` or `--uncommitted`
(combining them exits 2), and it ignores `--output-schema` (both verified
on codex-cli 0.146).

**Prompted pass** (plan critiques, walkthrough, operations, plan trace,
rebuttals, proposals, cases, cross-examination):

```bash
cd "<dir>" && umask 077 && codex exec --ephemeral --ignore-user-config -s read-only -c model_reasoning_effort="high" -o "<run folder>/<name>.out" - < "<run folder>/<name>.prompt.md" > "<run folder>/<name>.log" 2>&1
```

- `<dir>` is `<repo root>` when the leg reads the repo. In a directory
  that is not a git work tree, add `--skip-git-repo-check` after
  `--ignore-user-config` (without it: exit 1, "Not inside a trusted
  directory", empty output; with piped stdin it can hang instead).
- `codex exec -` takes stdin as its WHOLE prompt: the prompt file holds
  the instructions AND the material (patch, brief, pack, ledger), joined
  with `cat` first. Piping bare material sends a table with no
  instructions, and Codex summarises it instead of doing the task.

**Web auditor** (tri-research only):

```bash
cd "<run folder>/codex-cwd" && umask 077 && codex exec --ephemeral --ignore-user-config --skip-git-repo-check -C "<run folder>/codex-cwd" -s read-only -c model_reasoning_effort="high" -c tools.web_search=true -o "<run folder>/codex.out" - < "<run folder>/audit-codex.md" > "<run folder>/codex.log" 2>&1
```

`-c tools.web_search=true` is the working form; `--search` exists only on
the interactive TUI (exec exits 2, "unexpected argument"). The search tool
is server-side, so it works under `-s read-only` (verified on codex-cli
0.146).

**Co-coder:** the command is in /dual-plan, "Advanced: Codex as
co-coder". It is a write task, not a prompted review pass, so it has its
own validity rule (below).

## Validity, every review pass

A review or prompted pass counts only if all three hold, whatever the exit
code:

1. Its `-o` file exists and is non-empty ("Selected model is at capacity"
   exits 0 with no `-o` file and the error only in the log).
2. The reply is what the prompt asked for: the receipt it demands (for
   example `PLAN: <snapshot first line>`) and exactly one `Verdict:` line
   from the prompt's vocabulary, for a prompted pass; findings or a clean
   result (not a provisional verdict), for the built-in review.
3. The log holds no fatal diagnostic: "at capacity", an auth or login
   error, "failed to spawn code-mode host", a sandbox or permission
   denial, an unknown or unavailable model, "Not inside a trusted
   directory", "unexpected argument".

**Co-coder run.** Valid when it exited 0, its `-o` file is non-empty, the
log has no fatal diagnostic, and either `git -C "<run folder>/wt" diff`
shows changes or the `-o` reply says why it made none. No receipt and no
verdict line are required. Its diff is then reviewed by Claude and gated
by /dual-review like any other change.

## Time

- Give a pass 15 minutes before suspecting a hang: a ~270-line document at
  `high` took about 10. The log goes quiet once the files are read (a last
  line `failed to renew cache TTL: missing field base_instructions` is
  harmless); that silence is thinking. Hung = sustained 0.0% CPU on this
  run's process (run.md's stop check shows `%cpu`) and nothing new in the
  log. Never pipe a run through `| tail`, which hides progress until exit.
- **30 minutes:** stop it per run.md; it counts as failed.
- A failed pass gets **one retry**, which replaces it (not an extra leg).
  Still failed: report the pass as missing, by name, with the reason. A
  missing prompted pass never voids the built-in review, and the report
  never calls its question answered.

## Rebuttals (review skills)

A rebuttal is a prompted pass with the whole contract above: a prompt file
filled from `prompts/review-rebuttal.md` with the leg's standing-risks
block appended when the user named a list (egress.md), a background
launch with `-o` and `.log`, the 30-minute stop, one retry. Its
**receipt** is the reply's first line:
`REBUTTAL: <number of disputed findings> | <the first disputed finding's file:line, verbatim>`,
both matching the prompt. It is valid only with that receipt and with
every disputed finding answered under its own heading that quotes that
finding's file:line verbatim, with CONCEDE or DEFEND (or CONCEDE-GRADE or
DEFEND-GRADE plus a final grade), and the line `Verdict: DONE`. A bare
CONCEDE with no quote is a failed run, not a concession: re-send once.
Still failed: report the finding `[disputed]`, with "rebuttal failed" and
Claude's evidence; never drop it. Codex keeps its read-only shell for
rebuttals: re-reading the code is how it cites. Gemini rebuttals follow
the same contract (gemini.md, "Receipts").

## Notes

- macOS with the Codex desktop app: if `codex` is a symlink into the app
  bundle, the sibling helper `codex-code-mode-host` must be symlinked into
  the same directory too. Codex resolves that helper next to the invoked
  binary, and without it every run fails with "failed to spawn code-mode
  host" and a useless provisional verdict. Check where `codex` points with
  `ls -l` rather than assuming (as of 2026-07 it resolved to
  `/Applications/ChatGPT.app/Contents/Resources/codex`, not `Codex.app`).
- Never pass a prompt to `codex exec` as a quoted argument: in a
  background shell it waits forever on stdin ("Reading additional input
  from stdin..." in the log, no output; one leg sat like that for six
  hours), and quoted text is expanded by the shell (egress.md).
- Codex reads `AGENTS.md` for project context. If the repo has only a
  CLAUDE.md, consider keeping an `AGENTS.md` copy so both models see the
  same ground rules.
