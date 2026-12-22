# model-crosscheck

**An LLM council for Claude Code.** Multi-model AI review of your code, plans and
decisions, by models from rival companies.

[![Checks](https://github.com/SameerKhan/model-crosscheck/actions/workflows/check.yml/badge.svg?branch=master)](https://github.com/SameerKhan/model-crosscheck/actions/workflows/check.yml)
[![Version](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fraw.githubusercontent.com%2FSameerKhan%2Fmodel-crosscheck%2Fmaster%2Fplugins%2Fcrosscheck%2F.claude-plugin%2Fplugin.json&query=%24.version&label=version&color=0969da)](CHANGELOG.md)
[![MIT license](https://img.shields.io/badge/license-MIT-0969da)](LICENSE)

[Install](#install) · [Commands](#which-command-do-i-want) · [Does it work?](#is-a-second-model-worth-it) · [Models](#choose-your-models) · [Privacy](#before-you-use-it-on-private-work)

<br>

<picture>
  <source media="(prefers-color-scheme: dark) and (max-width: 600px)" srcset="docs/images/hero-dark-narrow.svg">
  <source media="(max-width: 600px)" srcset="docs/images/hero-light-narrow.svg">
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-dark.svg">
  <img alt="An example. Claude, Codex and Gemini each mark up the same eight lines of code. The report lists three bugs: all three models found that anyone can refund someone else's order, two found that the refund is never saved, and one found a crash." src="docs/images/hero-light.svg" width="100%">
</picture>

<sub>A made-up example: eight lines of code with three bugs. The bug all three models found goes first.</sub>

An AI model that misreads your code while writing it will usually misread it
again while checking it. A model from a different company makes different
mistakes, so it catches things the first one can't see.

This is a free plugin for [Claude Code](https://claude.com/claude-code) with
seven commands. Think of it as an LLM council for your work, or a second opinion
on every AI code review: Claude and OpenAI's Codex each look at it separately,
and the `tri` commands add Google's Gemini.
Claude then checks what they found and gives you one report. Where they still
disagree, you see both sides.

## How it works

<picture>
  <source media="(prefers-color-scheme: dark) and (max-width: 600px)" srcset="docs/images/how-dark-narrow.svg">
  <source media="(max-width: 600px)" srcset="docs/images/how-light-narrow.svg">
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/how-dark.svg">
  <img alt="Every model gets the same frozen copy of your work, scanned for secrets first. Each reads it without seeing what the others wrote. Claude then checks every finding, and if they still disagree you see both sides." src="docs/images/how-light.svg" width="100%">
</picture>

## Install

**1. Add the plugin.** In Claude Code, run:

```
/plugin marketplace add SameerKhan/model-crosscheck
/plugin install crosscheck@model-crosscheck
```

**2. Sign in to the other models.** You need the
[Codex CLI](https://developers.openai.com/codex/cli) (`codex login`), and for
the `tri` commands also Google's [Antigravity CLI](https://antigravity.google)
(run `agy` once).

**3. Try it.** On a branch with some changes, run:

```
/crosscheck:dual-review
```

You can also just ask, for example "tri review this branch".

## Which command do I want?

| When you are about to... | Claude + Codex | Claude + Codex + Gemini |
|---|---|---|
| **Build something** and want the plan tested first | [`/dual-plan`](docs/commands.md#plans-dual-plan-and-tri-plan) | [`/tri-plan`](docs/commands.md#plans-dual-plan-and-tri-plan) |
| **Merge a change** and want it reviewed | [`/dual-review`](docs/commands.md#reviews-dual-review-and-tri-review) | [`/tri-review`](docs/commands.md#reviews-dual-review-and-tri-review) |
| **Make a technical choice** that is hard to undo | | [`/tri-decide`](docs/commands.md#technical-choices-tri-decide) |
| **Make a business choice** that is hard to undo | | [`/tri-strategy`](docs/commands.md#business-choices-tri-strategy) |
| **Rely on a fact** such as a competitor's price | | [`/tri-research`](docs/commands.md#facts-tri-research) |

With the plugin, put `crosscheck:` in front: `/crosscheck:tri-review`.

[How each command works](docs/commands.md)

## What you get back

Every finding says who found it. This is a shortened, reworded example from a
real review of this repo:

| Found by | Finding |
|---|---|
| **Codex + Gemini** | The audit instructions never reach Codex, so it would summarise the table instead of checking it. |
| **Codex** | Read-only mode stops changes, not leaks. A malicious web page could still get private data into a search. |
| **Claude** | The worked example overstates its case. One answer was incomplete, not wrong. |

Each bug also says what sets it off, and whether the reviewer checked it in the
code or is assuming.

Start at the top. When two models that never saw each other's work point at the
same line, it is probably a real bug. Claude checks every finding against the
code before you see it. If the models still disagree after one reply each, you
see both sides and decide.

`/tri-decide` and `/tri-strategy` work differently. Those questions have no
single right answer, so everyone agreeing can just mean everyone shares the same
habit. They focus on where the models **disagree**.

### Is a second model worth it?

For finding bugs, yes. We compared the published runs of
[Cross-Review Bench](https://github.com/lploc94/cross-review-bench), a public
benchmark, on 120 known bugs in real open-source projects:

<picture>
  <source media="(prefers-color-scheme: dark) and (max-width: 600px)" srcset="docs/images/bench-dark-narrow.svg">
  <source media="(max-width: 600px)" srcset="docs/images/bench-light-narrow.svg">
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/bench-dark.svg">
  <img alt="Share of 120 known bugs found: Codex once 50%, Codex twice 57%, Codex and Claude 72%, Codex, Claude and Gemini 80%." src="docs/images/bench-light.svg" width="100%">
</picture>

Asking the same model twice helped a little. Asking a rival instead added three
times as much.

Those runs used slightly older models and that project's own prompts, not
these commands. The same test also found that a second reviewer did not help an
AI fix more of the bugs, so these commands check most fixes once and stop. Only
risky fixes, such as login or payments, and ones that grew past the finding get
another full review.

## What's new in 3.2

- **Every model judges from the same facts.** Claude can no longer use a fact it
  did not share with the others. What you hold back is held back from all of
  them, and the report says so.
- **Codex and Gemini can ask for evidence.** In `/tri-strategy` they see a list
  of the data you have, without the numbers, and say what they need. You approve
  that list before it is sent.
- **Gemini sees more in a code review.** It cannot search your project, so it is
  now handed the files that use what changed.

New in 3.1: code reviews also ask who else uses the changed code, plans stop
going in circles, and research checks its quotes against the saved page.

[Full changelog](CHANGELOG.md)

## Choose your models

Each command asks which models to use before it starts, with a recommended
choice first.

| | Default | You can also pick |
|---|---|---|
| **Claude** | Opus 5.6, high effort | a newer Opus, or higher effort |
| **Codex** | GPT-6.3 Astra, high | Astra at extra-high (deeper), GPT-6.2 Sol (faster) |
| **Gemini**, plans and decisions | Gemini 4 Carbon, high | Neon, Helium, or no Gemini |
| **Gemini**, reviews and research | Gemini 4 Neon, high | Carbon, Helium, or no Gemini |

To skip the question, add your choice to the command:

```
/crosscheck:tri-review fast
/crosscheck:tri-review deep
/crosscheck:tri-review codex=sol gemini=carbon
```

To never be asked, add a line like this to your own `~/.claude/CLAUDE.md`:

```
Crosscheck options: codex=astra gemini=neon
```

Claude's model is the one you set yourself. If it is not right, the command
stops and tells you to run `/model opus` and `/effort high`.

## Before you use it on private work

> [!IMPORTANT]
> **Your work goes to other companies.** The `dual` commands send it to OpenAI.
> The `tri` commands send it to OpenAI and Google.

- **What a command sends is scanned first** for known kinds of passwords and
  keys, and a hit stops it until you have looked. Files a model opens by itself
  are not scanned, so keep secrets out of your repo.
- **Codex and Gemini run read-only,** without your connected apps. Codex can
  still read any file your user account can. Gemini is blocked from the usual
  password and key files, but may be able to read others.
- **`/tri-strategy` shows you the business figures and quotes** it wants to
  send, and waits for your yes.

[Read the full privacy details](docs/privacy.md)

## When not to use it

A run makes several model calls, takes minutes, and uses your own Claude,
ChatGPT and Google limits. Skip it when:

- the change is small, like a rename or a text fix
- the decision is easy to undo: just try it
- you need one fact from one official page: just open the page
- you can't yet say what your limits are: a vague question gets a vague answer

## Requirements

- Claude Code, with Opus 5.6
- Codex CLI, tested on 0.179
- Antigravity CLI, tested on 1.6 (only for the `tri` commands)
- `bash`, `git` and `python3`
- macOS or Linux. On Windows, use WSL.

<details>
<summary><strong>Check your setup without using any quota</strong></summary>

<br>

```bash
[ -d model-crosscheck ] || git clone https://github.com/SameerKhan/model-crosscheck
bash model-crosscheck/plugins/crosscheck/crosscheck-shared/bin/preflight.sh codex=gpt-6.3-astra:high gemini=gemini-4-neon-high
```

For the `dual` commands only, leave out the `gemini=` part. If your Google plan
does not list Carbon or Neon, use
`gemini=gemini-helium-high`.

</details>

<details>
<summary><strong>Install without the plugin</strong></summary>

<br>

Use this or the plugin, not both, or you will have two copies of every command.
The commands then have short names, such as `/tri-review`.

```bash
[ -d model-crosscheck ] || git clone https://github.com/SameerKhan/model-crosscheck
git -C model-crosscheck pull --ff-only &&
mkdir -p ~/.claude/skills && rm -rf ~/.claude/crosscheck-shared.new &&
cp -r model-crosscheck/plugins/crosscheck/skills/* ~/.claude/skills/ &&
cp -r model-crosscheck/plugins/crosscheck/crosscheck-shared ~/.claude/crosscheck-shared.new &&
rm -rf ~/.claude/crosscheck-shared &&
mv ~/.claude/crosscheck-shared.new ~/.claude/crosscheck-shared
```

Run the same lines to update. Two rules:

- **Copy `crosscheck-shared/` too.** The commands stop if they can't find it at
  `~/.claude/crosscheck-shared/`.
- **Don't install into a repo's own `.claude/` folder.** A branch could then
  change the checks that review it, so the commands refuse to run from there.

</details>

<details>
<summary><strong>Update the plugin</strong></summary>

<br>

```
/plugin marketplace update model-crosscheck
```

If you installed this when it was called `dual-ai-skills`, read
[upgrading](docs/upgrading.md): the commands now start with `/crosscheck:`.

</details>

<details>
<summary><strong>Use it with Cursor, Antigravity or another editor</strong></summary>

<br>

The easiest way is to run Claude Code in your editor's terminal. The commands
are also plain text instructions plus bash scripts, so another agent can follow
them if you keep `skills/` and `crosscheck-shared/` side by side.

</details>

## Learn more

- [How each command works](docs/commands.md), with a real research example
- [What leaves your machine](docs/privacy.md)
- [Tips learned the hard way](docs/lessons.md), if you are connecting models yourself
- [Changelog](CHANGELOG.md)

## Thanks

Version 3.1 borrows ideas from
[flow-next](https://github.com/gmickel/flow-next),
[cross-review](https://github.com/lploc94/cross-review),
[adversarial-review](https://github.com/ng/adversarial-review),
[Codex plugin for Claude Code](https://github.com/openai/codex-plugin-cc),
[decent-skills](https://github.com/cochinescu/decent-skills),
[claude-codex-review](https://github.com/KamakuraCrypto/claude-codex-review),
[ARIS](https://github.com/wanshuiyin/Auto-claude-code-research-in-sleep) and
[LLM Council](https://github.com/karpathy/llm-council).

[MIT license](LICENSE)
