# Pausing a run, and the run log

Read this only when a run must stop and resume later, or when the user has
named a run-log file.

## Pausing

A plan run may pause for a quota reset, an owner's answer, or a build that
will outlive the session. Keep only the plan, the points ledger and a state
line, in a private directory the user names, outside every repo. If they name
none, ask for one. Still none: the run folder stays, the one exception to
"Cleanup, every run"; delete everything in it but the files below, and tell
the user its path and that it is theirs to delete. `<slug>` is a short name
for the run in lower-case letters, digits and dashes.

```bash
umask 077 && ! git -C "<paused dir>" rev-parse --is-inside-work-tree 2>/dev/null && P=$(mktemp -d "<paused dir>/<slug>.XXXXXX") && cp "<run folder>/plan.md" "$P/" && for f in ledger.md plan-approved.md plan-approved.md.sha256; do if [ -e "<run folder>/$f" ]; then cp "<run folder>/$f" "$P/" || { rm -rf "$P"; exit 1; }; fi; done && echo "PAUSED: $P"
```

No `PAUSED:` line: the copy failed. Keep the run folder. The printed path is
this run's own, so two runs with one slug cannot mix. Write `state.md` beside
the plan, one line: skill, date, plan version, next attempt number, complete
rounds, the options in use, open BLOCKER and SHOULD counts, why it paused,
what resumes it. Never keep replies, prompts, patches or packs. Tell the user
what was kept and where.

**Resume:** make a new run folder, copy the files back, go on at the recorded
attempt number. When the run ends, delete that exact folder:

```bash
rm -rf "<paused folder>" && test ! -e "<paused folder>" && echo GONE
```

At the start of a plan run, if the user has a paused directory, list it and
ask once about any folder older than 14 days. Never delete one unasked.

## Run log

Only if the user named a file, outside every repo. Never create one unasked,
and do not ask. One line per run, counts only: date, skill, options, rounds,
and per pass its minutes, findings by grade, confirmed, rejected, and
confirmed findings no other pass had. No project names, code, plan text or
finding text. If a defect the run missed turns up later, add a line saying
which leg had raised it, or `MISSED-BY-ALL`.
