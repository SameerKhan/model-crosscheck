# Gate: the Claude seat

Every crosscheck skill runs this check before its first step, and again just
before its final report, record or memo.

The Claude seat carries the run: it holds the repo context, checks the other
models' findings and writes the merge. All seven skills run it on **Opus 5.6
at effort `high`** (options.md).

1. **Model.** Read it from the session's environment context (the user can
   confirm with `/status`). Opus 5.6 passes, with or without `[1m]`; so does
   a newer Opus.
2. **Effort.** Run `printf '%s\n' "${CLAUDE_EFFORT:-unknown}"`. `high`,
   `xhigh` and `max` pass. `unknown`: go on, and say so in the report.

Anything else: **stop before the first step**, say what the session is on,
and ask the user to run `/model opus` and `/effort high`, then start again.
Claude cannot switch either by itself. If the user explicitly chooses to go
on as they are, do so, and name the model and effort in the report's first
line.

- Do not move the Claude leg into a subagent to get round the check: that
  changes who writes the blind findings.
- Blind findings come from the main loop, or from subagents pinned as below.
  `/code-review` may be an extra finder whose output the main loop checks;
  it is never the only Claude leg, because it picks its own workers' model.
- **Subagents:** pin every one with `model: "opus"` and `effort: "high"`. An
  agent type alone brings its own model. If the pin is refused, do the work
  in the main loop.
- **Siblings:** where two crosscheck skills, or a skill and a shared file,
  differ on a rule, follow the stricter one, tell the user in the report,
  and never edit a skill during a run.
