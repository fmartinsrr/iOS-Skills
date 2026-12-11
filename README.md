# apple-kit

One command gives an Apple-platform repo (iOS, iPadOS, watchOS, macOS, visionOS) a lean, agent-agnostic setup: a first-session command that writes AGENTS.md and focused docs, flows from sketch, idea, or bug to working code, curated Xcode skills, Swift rules, and safe permission defaults for Claude Code.

## Quick start

```sh
./install.sh ~/Projects/MyApp --dry-run   # preview
./install.sh ~/Projects/MyApp             # install or update
./install.sh --list                       # Xcode skill groups
```

Then open your agent in the app repo and run `/setup-repo`. In Claude Code, accept the trust prompt first: project instructions and permissions are ignored until you do.

## Daily flow

| You start with | Run |
|---|---|
| First session in a repo | `/setup-repo [extensive \| balanced \| quick]`: drafts the docs (extensive, the default, reads only the code; balanced uses existing docs as a map and checks every fact; quick trusts existing docs and checks only what looks doubtful), then reconciles them with existing docs (carries over what's still true; outdated or conflicting docs are changed, archived to `docs/outdated/`, or merged only with your approval); confirms capabilities with you (devices, accessibility, languages…), installs matching Xcode skill groups, writes AGENTS.md, CLAUDE.md (`@AGENTS.md`), `docs/agents/{architecture,ui,testing}.md` |
| A design sketch or screenshot | `/design-to-screen` |
| An idea | `/forge` → `/spec` → `/implement` |
| A well-known feature | `/spec` → `/implement` |
| A bug, crash, or slowness | `/diagnose` |
| How something works or flows | `/explain <question>`: one diagram (data flow, screen flow, launch, view tree, or feature map) plus a `file:line` walk-through; `simpler`, `deeper <node>`, and `save` follow up. `/explain app` maps launch, screens, features, and data into `docs/agents/app-map.md` |
| A project health review | `/audit`: read-only audit in `docs/audits/` with rated findings and suggested sessions; pick one, then `/spec docs/audits/<file>.md#S1` → `/implement` |
| Switching session or agent | `/handoff` |
| Text or UI reads as generated | `/stop-slop <file, text, view, or screenshot>`: removes AI writing patterns from prose and UI copy and AI design defaults from screens, keeping every fact. `/spec`, `/audit`, `/handoff`, `/setup-repo`, `/retro`, and commit and PR text from `/implement` run its writing pass before saving; `/design-to-screen` and `/implement` build views against its UI references |
| Agent setup grew messy | `/cleanup`: lists every skill, plugin, MCP server, and hook the repo sees (secrets never printed), then proposes removing or disabling what conflicts with the kit, duplicates it, is obsolete or broken, or doesn't fit. Project and personal changes only; user-level items get a command for you to run. `/setup-repo` runs it too |
| After a session | `/retro` |

The confirmed capabilities live in AGENTS.md, so `/spec` pre-decides its native checklist and `/implement` and `/design-to-screen` know which preview variants matter. Specs live in `docs/specs/<feature>.md`, split into slices. `/implement docs/specs/x.md#2` builds one slice test-first and reviews it against the spec. All of these are user-invoked, so they cost no context until you run them. AGENTS.md's "Start here" block points to their files, so any agent can follow a flow.

## Agent-agnostic layout

| In the app repo | What it is |
|---|---|
| `AGENTS.md` | The instructions, for every agent. Written by `/setup-repo` |
| `CLAUDE.md` | `@AGENTS.md` only |
| `docs/agents/*.md`, `docs/specs/` | Read on demand through pointers in AGENTS.md |
| `.agents/skills/` | Kit and Xcode skills. Codex and others read them here |
| `.agents/rules/swift.md` | Swift conventions |
| `.claude/skills/*`, `.claude/rules/*` | Symlinks into `.agents/` for Claude Code |
| `.claude/settings.json` | Claude permissions, merged: allow build and test commands; deny reading `.p12`, `.p8`, provisioning profiles, `.env` |
| `.claude/settings.local.json` | `outputStyle: Concise` (built into Claude Code). Personal, never committed |
| `.agents/apple-kit.json` | Manifest of what the kit owns and which groups are on |
| `.agents/apple-kit.local.json` | Where the kit lives on this machine, so `/setup-repo` can change groups. Never committed |

User-invoked skills set `disable-model-invocation: true` (Claude) and ship `agents/openai.yaml` with `allow_implicit_invocation: false` (Codex).

`Bash(xcodebuild *)` lets Claude build and test without asking. Builds run the project's script phases, so remove that rule in repos you don't trust.

## Xcode skill groups

Copied from the selected Xcode (`xcrun agent plugin path --plugin-format claude`, falling back to `xcrun agent skills export`), so they match your Xcode version and aren't committed here. Groups live in `xcode-skills.conf`:

- Always: `default` (modernize-tests, xctrace)
- Detected from the repo: `swiftui`, `ipad`, `macos`, `intents`, `ai`
- Opt-in: `a11y`, `l10n`, `siri`, `documents`, `security`, `xcode-mcp`, `all`

`install.sh` picks groups from the `default` set and what it detects; `/setup-repo` then adds or drops groups based on the capabilities you confirm. `--with a11y` is remembered, so plain re-runs keep it. `--without swiftui` drops a group even when it's detected. `xcode-mcp` adds Xcode's MCP server to `.mcp.json` for Claude; for Codex, run `codex mcp add xcode -- xcrun mcpbridge`. It needs Xcode running with the project open.

## Modes

- **Team** (default): everything is meant to be committed so teammates get it. The output style stays personal.
- **`--private`**: nothing appears in git. Kit paths, plus AGENTS.md, CLAUDE.md, `docs/agents/`, `docs/specs/`, and `docs/audits/` when untracked, go in `.git/info/exclude`; permissions go in `settings.local.json`. For client repos where you can't commit AI config.

## Update and remove

Re-run `install.sh` after pulling this repo or updating Xcode. It updates what it owns, prunes what it no longer ships, and skips files it didn't create. `./install.sh --uninstall <repo>` reverses everything except AGENTS.md, CLAUDE.md, and `docs/`.

## Working on this repo

`kit/` ships to app repos. `.agents/skills/` (symlinked into `.claude/skills/`) is for working on this repo: `/new-kit-skill`, `/update-kit`, and `writing-for-agents`. Run `scripts/check.sh` after any change; it enforces the size budget and smoke-tests install, re-install, private mode, migration, and uninstall.

## Keeping the kit current

Run `/update-kit` in this repo. It runs `scripts/upstream.sh check`, which compares `upstream.json` with the selected Xcode, the upstream repos the kit adapts (only the files it uses), Apple's HIG pages, and the installed Claude Code and Codex. It then proposes each port for your approval, pins what you reviewed, and adds a `CHANGELOG.md` entry. To evaluate a new source, run `/update-kit compare <git-url>`. App repos get the new version when you re-run `./install.sh <repo>` there.

Several kit skills are adapted from [mattpocock/skills](https://github.com/mattpocock/skills) (MIT); see `CREDITS.md`.

## Roadmap ideas

- Swift concurrency skill (Swift 6 migration, isolation errors): the biggest gap in Xcode's set.
- Opt-in format hook: run `swift format` (ships with Xcode) on edited files when the repo has a `.swift-format`.
- Issue tracker option for `/spec` (GitHub, Jira, Linear) instead of local files.
- Glossary and decision records (`domain-modeling` from mattpocock/skills) for large apps.
- CI: run `scripts/check.sh` on a macOS runner.
