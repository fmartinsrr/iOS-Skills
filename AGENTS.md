# apple-kit

Installs a lean, agent-agnostic setup into Apple-platform app repos (iOS, iPadOS, watchOS, macOS, visionOS): `./install.sh <repo>`.

## Layout
- `kit/`: EXTERNAL, installed into app repos. Skills and rules go to `.agents/` (any agent) and are symlinked into `.claude/`. `kit/settings.json` is merged into Claude settings, not copied.
- `xcode-skills.conf`: which Xcode-provided skills install, by group.
- `install.sh`: install, update, `--uninstall`, `--list`. Tracks what it owns in `<repo>/.agents/apple-kit.json`.
- `scripts/check.sh`: lints kit/ against the budget and smoke-tests install.sh. Run after every change.
- `.agents/skills/`: INTERNAL skills for working on this repo, symlinked into `.claude/skills/`.
- `CREDITS.md`: adapted sources and their licenses; adapted skill folders carry `LICENSE.md`.
- `upstream.json`: pinned sources (Xcode build, upstream repos and which kit files they feed, Apple HIG pages, Claude Code and Codex versions). `scripts/upstream.sh` checks, pins, and compares.
- `CHANGELOG.md`: one entry per version; tags are `vX.Y.Z`.

## App-repo flow the kit sets up
`/setup-repo` (first session) writes AGENTS.md, CLAUDE.md (`@AGENTS.md`), and `docs/agents/`. Then: sketch → `/design-to-screen`; idea → `/grill` → `/spec` → `/implement`; known feature → `/spec` → `/implement`; bug → `/diagnose`; how something works → `/explain` (`/explain app` builds the app map); project review → `/audit` → `/spec <audit>#S<n>`; messy agent setup → `/cleanup` (also part of `/setup-repo`); generated-sounding text or UI → `/stop-slop` (its writing pass also runs inside the other skills). Plus `/handoff`, `/retro`.

## Principles
- AGENTS.md holds the instructions; CLAUDE.md only imports it. Nothing agent-specific unless that agent needs it (Claude settings, output style).
- Lean beats complete. Every model-invocable skill description and every unscoped rule line costs context in every session of every app repo. Cheapest form first: Xcode skill > rule bullet > user-invoked skill > model-invoked skill.
- User-invoked skills: `disable-model-invocation: true` plus `agents/openai.yaml` with `allow_implicit_invocation: false`.
- Never clobber app-repo files: install.sh only writes or deletes paths in its manifest and skips existing unmanaged ones.
- No project-specific content in kit/. Project facts go in the app repo's AGENTS.md and `docs/agents/` via `/setup-repo`.
- Don't commit Xcode skills here; install.sh copies them from the local Xcode.
- install.sh must run on stock macOS: bash 3.2 and the system jq. No Homebrew dependencies.

## Workflows
- Writing skills, AGENTS.md, or docs agents read: follow `.agents/skills/writing-for-agents/SKILL.md`.
- Add or change kit content: `/new-kit-skill`.
- Keep the kit current (Xcode, upstream skills, HIG, agent conventions), or compare a new source: `/update-kit`.
