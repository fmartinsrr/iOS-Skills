# Cleanup criteria

## Categories

### Conflict: changes what the kit or the project does
- Same name as a kit skill. The inventory flags it. A user-level skill beats a project skill with the same name, so the kit's version never runs.
- Same job as a kit skill under another name, with different rules, so the agent may pick either: spec writing (`to-spec`), test-first loops (`tdd`), debugging (`diagnosing-bugs`, `engineering:debug`), code review against a spec, project audits, AGENTS.md or CLAUDE.md generators, anti-slop writing (`stop-slop`, `humanizer`, `unslop`, `slopbeth`), code explainers and tutors (`teach`, `wait-what`, other explain skills).
- Instructions that contradict AGENTS.md, `.agents/rules/`, or `docs/agents/`: "use XCTest for new tests", "always ObservableObject", "commit after every change".
- Hooks that block or rewrite what the kit relies on. Example: Xcode's `xcodebuild-guard` denies `xcodebuild`, which is fine only when the `xcode-mcp` group is on. Also formatters that fight the project's formatter.
- Instruction files that all load and disagree: a CLAUDE.md with its own content next to AGENTS.md, nested AGENTS.md files, `.cursorrules`.

### Duplicate: the same thing twice
- Unmanaged copies of Xcode skills, such as `.claude/skills/swiftui-specialist` from an old `xcrun agent skills export`. They go stale and block the installer, which skips paths it doesn't own. Remove them, then re-run the installer.
- One MCP server configured in two scopes, or two servers for one job (XcodeBuildMCP and Xcode's `mcpbridge`).
- Legacy `.claude/commands/*.md` that a skill has replaced.

### Obsolete
- Version-specific skills for an older Xcode or OS (`*-whats-new-26` with Xcode 27 selected).
- Skills or rules built on APIs or tools the project has dropped (CocoaPods after a move to SPM, UIKit-only guidance in an all-SwiftUI app).

### Broken
- MCP server command MISSING; skills pointing at tools or files that don't exist; hooks calling missing scripts.

### Not a fit
- Skills, plugins, or MCP servers for technology the project doesn't use: web frameworks, Android, backend databases, browser automation, office documents, SaaS tools the team doesn't use. Judge against Capabilities and imports; ask when it depends on plans.
- High context cost for little use: model-invoked skills with long descriptions that rarely fire here. Prefer `name-only` or `user-invocable-only` over removal.

### Keep
Anything the project uses or the user confirms.

## Actions by scope

Claude settings below go in `.claude/settings.local.json` (you only) unless the team wants them in `.claude/settings.json`.

- **Project file, tracked in git**: remove with `git rm`. Undo: `git restore --staged --worktree <path>` or revert the commit.
- **Project file, untracked**: move to `.agents/backup/<yyyy-mm-dd>/` (git ignores it). Undo: move it back.
- **Skill, project or user level (Claude)**: `"skillOverrides": {"<name>": "off"}`. Other values: `"name-only"` (listed without description), `"user-invocable-only"` (hidden from the model, still runs as `/name`). Keys are plain skill names; plugin skills aren't affected.
- **Plugin (Claude)**: `claude plugin disable <id> --scope local` turns the whole plugin off for this project. Uninstalling (`claude plugin uninstall <id>`) affects every project: the user's call.
- **Project `.mcp.json` server**: team: delete the entry. You only: `"disabledMcpjsonServers": ["<name>"]`.
- **Local-scope MCP server (this repo only)**: `claude mcp remove <name> -s local`.
- **User-scope or plugin MCP server**: the user turns it off in `/mcp` for this project. `claude mcp remove <name> -s user` affects every project: the user's call.
- **Hook in project settings**: delete its entry. There is no per-hook switch; `"disableAllHooks": true` is a last resort.
- **Hook at user or plugin level**: disable the plugin locally, or report it.
- **Codex MCP server**: in the trusted project's `.codex/config.toml`, `[mcp_servers.<name>]` with `enabled = false`.
- **Codex skill**: `[[skills.config]]` with `name = "<name>"` and `enabled = false`. Documented for `~/.codex/config.toml`; project-level support is unconfirmed, so verify with `/skills` in Codex.
- **Org-synced skills and plugins**: not removable here. Use `skillOverrides` or the local plugin disable; otherwise report.

Never edit `~/.claude`, `~/.claude.json`, `~/.codex`, or `~/.agents` from this skill: give the user the exact command and say it affects every project.
