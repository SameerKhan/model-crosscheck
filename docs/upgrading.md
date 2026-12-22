# Upgrading from dual-ai-skills

[Back to the README](../README.md)

This repo was `SameerKhan/dual-ai-skills` until 2026-07-25. It shipped two
skills then; it ships seven now, five of them three-model, so "dual" described
the wrapper badly. `model-crosscheck` names the mechanism instead (independent
models cross-checking each other), which stays accurate at two models, three,
or more.

The identifiers moved with it, in v2.0.0:

| | before | now |
|---|---|---|
| marketplace | `dual-ai-skills` | `model-crosscheck` |
| plugin | `dual-ai` | `crosscheck` |
| install | `dual-ai@dual-ai-skills` | `crosscheck@model-crosscheck` |
| namespace | `/dual-ai:tri-review` | `/crosscheck:tri-review` |

**The existing skill names did not change**: `dual-plan`, `dual-review`,
`tri-plan`, `tri-review` (`tri-decide`, `tri-strategy` and `tri-research` were
added after the rename). "dual" and "tri" are wrong as an umbrella but exactly
right at the skill level, where they tell you how many models that particular
workflow runs. So `/crosscheck:dual-plan` is not a typo: a two-model plan
inside the crosscheck plugin.

## If you installed before 2026-07-25

**Your install is not orphaned, but one thing does change.** Refresh first:

```
/plugin marketplace update dual-ai-skills
```

Claude Code then recognizes the rename: `/plugin list` marks the entry
*"Renamed to crosscheck"*, because this repo ships
`"renames": {"dual-ai": "crosscheck"}`. Two consequences, both verified
against Claude Code 2.1.215:

- **The plugin now answers to `crosscheck`, not `dual-ai`.** After the
  refresh, `crosscheck@…` resolves and `dual-ai@…` does not.
- **Your marketplace keeps its old registration key.** Claude Code does not
  re-key a marketplace when the manifest's `name` changes, so yours stays
  `dual-ai-skills` and the plugin is addressed as `crosscheck@dual-ai-skills`.
  (That is the *marketplace* key that's old, not the plugin name.)

**What actually breaks: the skill namespace.** Skills move from `/dual-ai:*`
to `/crosscheck:*`. Saved prompts, docs, or scripts that say
`/dual-ai:tri-review` must be updated to `/crosscheck:tri-review` by hand. No
mechanism can rewrite those for you.

**Optional, purely cosmetic:** if you want the marketplace to show up under
its new name too:

```
/plugin marketplace remove dual-ai-skills
/plugin marketplace add SameerKhan/model-crosscheck
/plugin install crosscheck@model-crosscheck
```

This step is manual because the `renames` map migrates a *plugin* name within a
marketplace; it cannot migrate a *marketplace* id.

**If your organization pins marketplace sources in managed settings** (via
`strictKnownMarketplaces` or `extraKnownMarketplaces`), note that those
allowlists match on the *source*, not the marketplace name: a marketplace
registered from a source that isn't allowlisted is ignored. Existing
registrations continue to work through the redirect, but before anyone adds
the marketplace fresh, an administrator should allowlist the new source:

```
SameerKhan/model-crosscheck
```

The old source (`SameerKhan/dual-ai-skills`) also still resolves via redirect,
so it can be kept alongside the new one during a transition.
