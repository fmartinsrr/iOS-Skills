# Changelog

Pre-1.0 versioning: the minor version goes up for new or changed skills and behavior, the patch version for fixes and doc updates. Tags are `vX.Y.Z`. Each app repo records its installed version in `.agents/apple-kit.json`.

## 0.7.0 (unreleased)

- `/update-kit` replaces `/sync-xcode`. It checks Xcode, the adapted upstream skills, Apple HIG pages, and the Claude Code and Codex versions against `upstream.json`, then proposes ports for approval.
- `scripts/upstream.sh` checks sources, pins reviewed versions, and fetches candidate repos to compare.
- The installer reports the kit version from git tags.
- `/grill` is now `/forge`.
- Hand-overs between skills (`/forge` → `/spec`, `/spec` → `/implement`, `/audit` → `/spec`, `/setup-repo` → `/explain app`) continue by reading the next skill's file when the user agrees, since user-invoked skills can't be called as tools. The AGENTS.md template says the same.
- Implement gate: when an `/implement` or `/design-to-screen` turn ends, `gate.sh` checks the changed Swift files for leftover `[DEBUG-` logging, merge-conflict markers, possible hard-coded secrets, the project's swift-format or SwiftLint findings, and tests that differ only in values. It sends the agent back for at most 2 rounds and is silent when clean. Claude runs it through a skill hook; Codex runs it as the skill's last step, or through `.codex/hooks.json` with `--with codex-hooks`. An optional compile check is set in `.agents/gate.json`, and `--notify` sends a macOS notification when the turn finishes.
- Test rules in `/implement` against redundant tests, and a near-duplicate test check in `/audit`.
- `/setup-repo` reconciles its drafts with existing docs: it carries over still-true knowledge, lists outdated or conflicting docs with evidence, and changes, archives (`docs/outdated/`), or merges them only with approval. Three modes set how far it relies on existing docs: extensive (default; drafts from the code with docs closed), balanced (docs as a map, every fact checked), and quick (docs as the source, code checked where they look doubtful).
- `/explain`: answers how part of the app works with one diagram (data flow, screen flow, launch sequence, view tree, or feature map) and a `file:line` walk-through, marking unverified hops. Follow-ups `simpler`, `deeper`, and `save`. `/explain app` builds `docs/agents/app-map.md`, and defined terms go to `docs/agents/glossary.md`; other skills read both.

## 0.6.0

- `/stop-slop` with writing, UI copy, and native UI references. `/spec`, `/audit`, `/handoff`, `/setup-repo`, `/retro`, and `/implement` run its writing pass; views are built against its UI references.
- Code-slop checklist in `/implement`'s review.

## 0.5.0

- `/cleanup`, also run by `/setup-repo`: inventories skills, plugins, MCP servers, and hooks, and removes or disables per project what conflicts with the kit or doesn't fit.

## 0.4.0

- `/audit`: read-only project audit with rated findings and suggested development sessions. `/spec` accepts an audit session.

## 0.3.0

- `/setup-repo` confirms capabilities, records them in AGENTS.md, and installs the matching Xcode skill groups.

## 0.2.0

- Agent-agnostic layout: AGENTS.md holds the instructions, `.agents/` holds skills and rules, `.claude/` gets symlinks.
- `/setup-repo`, `/grill`, `/spec`, `/implement`, `/design-to-screen`, `/diagnose`, `/handoff`, `/retro`, several adapted from mattpocock/skills.

## 0.1.0

- Installer with curated Xcode skills, `xcode-build`, the Swift rule, the Concise output style, and permission defaults.
