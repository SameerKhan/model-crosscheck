# Crosscheck

An LLM council for Claude Code. Claude, OpenAI Codex and, if you want it, Google
Gemini check your code, plans and decisions separately. Claude then checks what
they found and gives you one report.

| When you are about to... | Command |
|---|---|
| Build something | `/crosscheck:dual-plan` or `/crosscheck:tri-plan` |
| Merge a change | `/crosscheck:dual-review` or `/crosscheck:tri-review` |
| Make a technical choice that is hard to undo | `/crosscheck:tri-decide` |
| Make a business choice that is hard to undo | `/crosscheck:tri-strategy` |
| Rely on a fact | `/crosscheck:tri-research` |

The `dual` commands use Claude and Codex. The `tri` commands add Gemini.

## What you need

- Claude Code with Opus 5.6
- The [Codex CLI](https://developers.openai.com/codex/cli), signed in with your
  own ChatGPT account
- For the `tri` commands, Google's [Antigravity CLI](https://antigravity.google),
  signed in with your own Google account
- `bash`, `git` and `python3`, on macOS, Linux or WSL

## What leaves your computer

The `dual` commands send your work to OpenAI. The `tri` commands send it to
OpenAI and Google. It goes through the tools you signed in to, under your own
accounts. The plugin has no server of its own and collects nothing. What a
command sends is scanned for known kinds of passwords and keys first, and
`/tri-strategy` asks before it sends business figures.

Read the [full privacy details](https://github.com/SameerKhan/model-crosscheck/blob/master/docs/privacy.md)
and [how each command works](https://github.com/SameerKhan/model-crosscheck/blob/master/docs/commands.md).
Found a problem? [Open an issue](https://github.com/SameerKhan/model-crosscheck/issues).
