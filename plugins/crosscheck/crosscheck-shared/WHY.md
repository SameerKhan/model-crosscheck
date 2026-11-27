# Why the crosscheck rules exist

Rationale only. The skills and the other shared files hold the rules;
nothing here is a step. Read it when a rule looks arbitrary. CHANGELOG.md
at the repository root has the release-by-release history.

## Plans

- **The 3-round aim.** A plan that took 12 rounds showed where they went:
  early correctness rounds found wrong readings of existing behaviour the
  claims table never listed (hence behaviour rows and round 0); the
  authorization lens kept re-arguing infrastructure every plan shares;
  owner decisions stayed open BLOCKERs for rounds after a critic had named
  them (hence OWNER-DECISION); new blockers kept landing on the previous
  round's fixes (hence "check the fix"); one critic first returned both
  lenses on one version in round 10 (hence "complete rounds").
- **Two lenses.** Three model rounds under one correctness-only prompt
  converged, one outright SOUND. A later pass, same model, same CLI, same
  effort, asked instead whether the plan was safe to run unattended
  against production, and at once found credential enforcement, SSRF,
  shared-environment mutation and data-retention defects all three rounds
  had missed. The capability was there; the question was not.
- **No unreviewed changes.** One plan shipped ten amendments after the cap
  that no critic ever saw.
- **Change-only rounds and dropping a lens early were cut** (2.9.0):
  both would have weakened the final-plan guarantee.
- **Execute state machines.** A cleanup supervisor passed three model
  reviews; a bug that made every timeout report as a fatal error, and an
  unreaped zombie that faked a liveness check, surfaced only when the code
  ran.
- **25 minutes for Gemini on plans.** At 15 minutes it timed out on a large
  plan's authorization lens.

## Reviews

- **Stale Gemini citations.** Gemini cited local checkouts thousands of
  commits behind even when pointed at, and run inside, the right worktree.
- **Hollow CLEAN.** Piping the diff to `agy -p` returned "I am checking
  the git diff now. CLEAN", an inspection that never happened. Hence the
  required receipts.
- **Codex stdin hang.** A background review leg sat six hours blocked on
  stdin. Measured on codex-cli 0.146: 51 s with a pipe held open for 45 s,
  5 s with `< /dev/null`.
- **15 minutes before calling Codex hung.** A healthy run was once killed
  at 8 minutes by mistake.
- **"At capacity" exits 0**: no `-o` file, the error only in stderr, the
  shell reported success.
- **Gemini rebuttals may not run commands.** A headless rebuttal that
  tried to reproduce a failure died on the permission auto-deny and
  returned nothing.
- **The built-in Codex review stays on playbook diffs.** A proposal to
  replace it there was itself reviewed and lost: it had found real defects
  on playbook diffs (2.10.0).
- **Prompts in files.** A prompt passed inside double quotes lets the
  shell run any backtick or `$(...)` in it: a quoted finding, a code
  citation, or a standing-risks list full of backticked command names
  would execute locally and send its output to the vendor (2.15.1).

## Decision skills

- **The source, never the vote.** All three legs read the same pricing
  page; two produced the same number from different billing terms.
  Counting agreement would have merged two different claims into one
  confident, wrong monthly price (details in /tri-research).
- **Config isolation for every Codex leg.** A Codex leg that loads the
  user's MCP servers next to fetched pages and customer quotes is an
  exfiltration path; `--ignore-user-config` closes it on the Codex side.
