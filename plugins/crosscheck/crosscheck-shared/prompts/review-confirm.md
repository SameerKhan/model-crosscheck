A change was reviewed and then fixed. Below, in order: the findings that were open, a standing-risks list, and the git diff as it now stands (it starts at its first `diff --git` or `---` line). Do two things only.

(1) For each finding, by its ID, answer CLOSED or NOT CLOSED, with the file:line in the current code that shows it.
(2) Read each fix itself. Name anything the fix breaks or newly exposes, graded BLOCKER (a failure the fix causes, named concretely), SHOULD or NIT, with file:line.

Do not re-review the rest of the change. Read files inside the repository only. Never open credential stores (`~/.claude.json`, `~/.codex/`, `~/.gemini/`, `~/.aws/`, `~/.ssh/`, `.env*`, keychains). Do NOT edit files. End with the line `Verdict: CLOSED` if every finding is closed and no new BLOCKER exists, else `Verdict: OPEN`.

Findings:

<FILL: each open finding in full: its ID, its file:line, the finding, its grade, and what was changed to fix it>
