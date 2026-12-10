# apple-kit

One command gives an Apple-platform repo (iOS, iPadOS, watchOS, macOS, visionOS) a lean Claude Code setup: curated Xcode skills, a few kit skills, Swift rules, the built-in Concise output style, and safe permission defaults.

## Quick start

```sh
./install.sh ~/Projects/MyApp --dry-run   # preview
./install.sh ~/Projects/MyApp             # install or update
./install.sh --list                       # Xcode skill groups
```

Then open Claude Code in the app repo (accept the trust prompt; project permissions are ignored until you do) and run `/init-claude-md`. It writes a short CLAUDE.md with verified build and test commands.

## What gets installed

| In the app repo | Source | Notes |
|---|---|---|
| `.claude/skills/xcode-build/` | kit | Low-output build, test, and xcresult recipes |
| `.claude/skills/init-claude-md/` | kit | `/init-claude-md`; costs no context until you run it |
| `.claude/rules/swift.md` | kit | Swift rules; loads only when Claude touches `.swift` files |
| `.claude/settings.local.json` | install.sh | `outputStyle: Concise` (built into Claude Code). Personal, never committed |
| `.claude/skills/<xcode-skill>/` | your Xcode | `default` group, detected groups, and `--with` groups |
| `.claude/settings.json` | `kit/settings.json` | Merged. Allows build and test commands; denies reading `.p12`, `.p8`, provisioning profiles, `.env` |
| `.claude/apple-kit.json` | install.sh | Manifest of what the kit owns |

`Bash(xcodebuild *)` lets Claude build and test without asking. Builds run the project's script phases, so remove that rule in repos you don't trust.

## Xcode skill groups

Skills are copied from the selected Xcode (`xcrun agent plugin path --plugin-format claude`, falling back to `xcrun agent skills export`), so they match your Xcode version and aren't committed here. Groups live in `xcode-skills.conf`:

- Always: `default` (modernize-tests, xctrace)
- Detected from the repo: `swiftui`, `ipad`, `macos`, `intents`, `ai`
- Opt-in: `a11y`, `l10n`, `siri`, `documents`, `security`, `xcode-mcp`, `all`

`--with a11y` is remembered, so plain re-runs keep it. `--without swiftui` drops a group even when it's detected. `xcode-mcp` also adds Xcode's MCP server (`xcrun mcpbridge`) to `.mcp.json`; it needs Xcode running with the project open.

## Modes

- **Team** (default): everything is meant to be committed so teammates get it. The output style stays personal.
- **`--private`**: nothing appears in git. Paths go in `.git/info/exclude` and permissions go in `settings.local.json`. Use this for client repos where you can't commit AI config.

## Update and remove

Re-run `install.sh` after pulling this repo or updating Xcode. It updates what it owns, prunes what it no longer ships, and skips files it didn't create. `./install.sh --uninstall <repo>` reverses everything except CLAUDE.md.

## Working on this repo

`kit/` is what ships to app repos. `.claude/` is only for working on this repo: `/new-kit-skill` and `/sync-xcode`. Run `scripts/check.sh` after any change; it enforces the size budget and smoke-tests install, re-install, and uninstall.

## Roadmap ideas

- Swift concurrency skill (Swift 6 migration, isolation errors): the biggest gap in Xcode's set.
- Opt-in format hook: run `swift format` (ships with Xcode) on edited files when the repo has a `.swift-format`.
- `--global` flag: install the output style in `~/.claude` for every session.
- Ship as a Claude Code plugin marketplace once stable, so updates don't need a re-run. The trade-off is namespaced skill names and a per-user install.
- CI: run `scripts/check.sh` on a macOS runner.
