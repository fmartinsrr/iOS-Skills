# apple-kit

Installs a lean Claude Code setup into Apple-platform app repos (iOS, iPadOS, watchOS, macOS, visionOS): `./install.sh <repo>`.

## Layout
- `kit/`: EXTERNAL. Copied into app repos' `.claude/` (skills, rules, and output-styles if any). `kit/settings.json` is merged, not copied.
- `xcode-skills.conf`: which Xcode-provided skills install, by group.
- `install.sh`: install, update, `--uninstall`, `--list`. Tracks what it owns in `<repo>/.claude/apple-kit.json`.
- `scripts/check.sh`: lints kit/ against the budget and smoke-tests install.sh. Run after every change.
- `.claude/`: INTERNAL. Skills and settings for working on this repo only.

## Principles
- Lean beats complete. Every model-invocable skill description and every unscoped rule line costs context in every session of every app repo. Cheapest form first: Xcode skill > rule bullet > skill > nothing.
- `disable-model-invocation: true` for skills only run on request (zero context until invoked).
- Never clobber app-repo files: install.sh only writes or deletes paths in its manifest and skips existing unmanaged ones.
- No project-specific content in kit/. Project facts go in the app repo's CLAUDE.md via `/init-claude-md`.
- Don't commit Xcode skills here; install.sh copies them from the local Xcode.
- install.sh must run on stock macOS: bash 3.2 and the system jq. No Homebrew dependencies.

## Workflows
- Add or change kit content: `/new-kit-skill`.
- After an Xcode update: `/sync-xcode`.
