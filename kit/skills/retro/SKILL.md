---
name: retro
description: Review a finished session and propose changes to the agent environment (docs, rules, checks, tooling) so the next session goes better.
disable-model-invocation: true
metadata:
  source: "Adapted from mattpocock/skills retro (MIT, see LICENSE.md)"
---

# /retro

Improve the **environment**, not the code. Default to the current session unless the user names another.

## Look for

- **Navigation**: time spent finding things. Fix with a pointer in AGENTS.md or a line in `docs/agents/*.md`.
- **Automated checks**: mistakes a tool could catch. Look at what exists first (SwiftLint, swift-format, warnings as errors, test plans, CI in `.github/workflows/` or `ci_scripts/`). A check that exists but isn't wired up is the finding. A repo with no CI or pre-commit check is a finding too.
- **Conventions**: a judgment call the agent got wrong. Add it to `docs/agents/*.md` or `.agents/rules/`. A mechanical pattern (banned API, file location) gets a lint rule instead.
- **AGENTS.md size**: anything over ~60 lines or not needed every session moves to `docs/agents/` behind a pointer.
- **No-ops**: instructions the agent follows anyway. Delete them.
- **Tool economy**: expensive calls (full build logs, broad searches). Point to cheaper recipes in the xcode-build skill or a script.
- **Information access**: something crucial the agent couldn't see (logs, a design, an API). Suggest how to expose it.

## Report

List candidates by impact, each with the exact change (file and line). Apply only the ones the user approves. Text added to docs or rules gets the writing pass (`.agents/skills/stop-slop/SKILL.md`, embedded mode).

If a change would help every Apple repo, not just this one, mark it **kit**: it belongs in apple-kit, not here.
