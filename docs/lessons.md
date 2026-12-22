# Tips learned the hard way

[Back to the README](../README.md)

These are built into the scripts now. They are here for anyone wiring up
their own.

- **Close Codex's stdin.** `codex exec` waits for stdin to end before it
  starts, even with the prompt as an argument. Run in the background with
  stdin open, it hangs at 0% CPU. One review sat like that for six hours.
- **`--ignore-user-config` is not isolation.** It skips your MCP servers but
  leaves connected apps, plugins, hooks, subagents and web search on. Each
  needs its own switch; see
  [`leg.sh`](../plugins/crosscheck/crosscheck-shared/bin/leg.sh).
- **Never let a scan fail open.** Ours printed CLEAN when its pattern file was
  missing. Test that a check can say no.
- **Demand a read receipt.** A model handed a file path can return a fluent
  "CLEAN" without opening the file. Make it open with a line only a real read
  can produce, and check that line by script.
- **Require a last line too.** A reply cut off halfway reads like a short
  clean one unless it must end with a verdict.
- **Pin every seat, Claude's included.** It checks the others' findings and
  writes the merge, so it caps the whole run.
- **All Gemini models share one quota.** Switching model does not help when it
  runs out.
- **Review commits from a clean checkout.** In your working folder a reviewer
  also reads the edits you have not committed.
- **Never let both models write to the same working tree.** One drives, the
  other critiques. The optional co-coder mode in `/dual-plan` uses an
  isolated `git worktree` for exactly this reason, and critique/review runs
  always pass an explicit sandbox flag (`-s read-only` for Codex,
  `--sandbox` for Gemini) rather than trusting the user's defaults. The
  diff under review is untrusted input; prompt-level "don't run commands"
  text is not a boundary.
- **Keep a standing-risks list.** Some concerns are true of the whole
  toolchain (the sandboxes block writes, not reads; safety rules are prompt
  text), and an operations pass will raise them on every run.
  `plugins/crosscheck/skills/tri-review/standing-risks.example.md` is a
  starter (installed as a plugin, it is under
  `~/.claude/plugins/cache/model-crosscheck/crosscheck/<version>/skills/tri-review/`):
  copy it out, edit it, and name its path in your CLAUDE.md. Matching findings are then reported
  by reference, and only "made worse by this change" makes one a blocker.
- **Run a whole-repo walkthrough now and then, outside any review.** Ask
  Codex and Gemini to walk every skill or runbook as an agent executing it
  literally. Diff review cannot see a bug that sits in lines no change
  touches: one such pass over this repo found prompt plumbing broken in two
  skills that several diff reviews had no way to reach.
- **Cap the argument loops** (3 rounds for plans, 1 rebuttal for reviews).
  Two LLMs will trade nits forever if you let them.
- **Keep an `AGENTS.md` in your repos** (Codex reads it automatically). A
  copy of your CLAUDE.md works, both models should see the same ground
  rules.
- macOS Codex desktop app: if you symlink `codex` out of the app bundle,
  symlink its sibling `codex-code-mode-host` into the same directory too, or
  every run dies with "failed to spawn code-mode host". Check where `codex`
  actually points with `ls -l`, as of 2026-07 it lives in
  `/Applications/ChatGPT.app/Contents/Resources/`, not `Codex.app`.
