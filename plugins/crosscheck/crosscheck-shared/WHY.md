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
  stdin; `leg.sh` now closes or feeds it. Measured on codex-cli 0.146: 51 s with a pipe held open for 45 s,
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

- **The reach pass (3.1.0).** Reviewers told to look for "correctness,
  security, data loss" kept missing the same kinds of bug: valid users locked
  out, promises the code does not keep, work repeated on every request. A
  small test used ten pull requests from the public
  [Cross-Review Bench](https://github.com/lploc94/cross-review-bench), picked
  because Codex had missed a bug in eight of them there (the other two have
  no planted bug). Of 14 known bugs the built-in review found 13, the same
  13 when run twice, and the reach pass found all 14. It also found real bugs
  outside the answer key. The prompt was written after seeing which bugs had
  been missed, so read this as a sign, not a measurement.
- **At most eight findings in full.** The first version of that prompt wrote
  about 1,700 words a change. With the limit it wrote about 460 and still
  found all 14.
- **Everyone chooses the evidence (3.2.0).** All three models already argued from
  one pack, but Claude alone decided what went in it. The others now say what
  they need before the evidence is pulled, and Claude may not use a fact it did
  not share.
- **Doubt is labelled, not hidden.** A prompt that says to drop uncertain
  findings loses real ones. ASSUMED names what to look up instead.
- **Different models beat the same model twice.** In that benchmark's
  published runs, on 120 known bugs in real open-source projects, one Codex
  run found 50%, two Codex runs 57%, Codex and Claude 72%, all three 80%.
  Compare the numbers with each other only: the list of known bugs was partly
  built from what these reviewers found.

## Decision skills

- **The source, never the vote.** All three legs read the same pricing
  page; two produced the same number from different billing terms.
  Counting agreement would have merged two different claims into one
  confident, wrong monthly price (details in /tri-research).
- **Isolation takes more than `--ignore-user-config`.** That flag skips the
  user's MCP servers but, on codex-cli 0.179, leaves connected apps, plugins,
  hooks, subagents and web search on. A leg with those next to fetched pages
  and customer quotes is an exfiltration path, so `leg.sh` turns each off.
- **The web auditor has no shell.** Web access plus a shell lets a hostile
  page ask for a local file and carry it out in a search. In a live test
  without the shell it could still open pages and could not read a text file.
- **Gemini reads saved pages.** It has search but no page fetch.

## Scripts and choices

- **Scripts, not snippets.** The rules used to be command lines to copy. A
  whole-repo review found the copies wrong in ways text cannot catch: a
  secret scan that said CLEAN when its pattern file was missing, a stop check
  that missed Gemini and could kill a healthy pass, a hand-over patch that
  left out new files. Each is now one script with tests
  (`scripts/test-tools.sh`).
- **No Gemini fallback model.** All its models share one limit, so the old
  fallback could not work when the quota ran out.
- **Commits are reviewed in a clean checkout.** From the live tree the
  built-in review also read uncommitted edits.
- **One shared procedure per pair.** /dual-review and /tri-review, and the two
  plan skills, were near copies that drifted. Each pair now has one file.
- **The menu asks about models, never about safety.** Depth and cost are the
  user's to choose; blindness, pinning and the scan are what make the result
  mean anything.
- **No PowerShell table.** It was never tested, and a second copy of each
  command is a second thing to drift.
