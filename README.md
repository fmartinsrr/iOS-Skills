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
| A repo's first session | `/setup-repo` |
| A design sketch, screenshot, or Figma frame | `/design-to-screen` |
| An idea | `/forge` → `/spec` → `/implement` |
| A well-known feature | `/spec` → `/implement` |
| A bug, crash, or slowness | `/diagnose` |
| A question about how something works | `/explain` |
| A project health review | `/audit` → `/spec <audit>#S1` → `/implement` |
| Text or a screen that reads as generated | `/stop-slop` |
| An agent setup that grew messy | `/cleanup` |
| Moving to another session, agent, or colleague | `/handoff` |
| The end of a session | `/retro` |

Every command runs only when you type it, so none of them costs context before that. AGENTS.md's "Start here" block points to their files, so any agent can follow a flow.

## Commands

### /setup-repo

Sets up the repo's agent docs and tools in the first session; re-run it to refresh.

```
/setup-repo            # extensive (default): docs from the code, then reconciled with existing docs
/setup-repo balanced   # existing docs as a map, every fact checked in the code
/setup-repo quick      # existing docs first; code checked only where they look doubtful
```

You get one round of questions (capabilities such as "Is iPad supported? Is VoiceOver required?", outdated docs, setup cleanup), then AGENTS.md, CLAUDE.md, `docs/agents/`, the matching Xcode skills, and a cleaner agent setup. Existing docs change only with your approval: corrected, archived to `docs/outdated/`, or merged.

### /design-to-screen

Builds a screen from a design, using the app's components and tokens.

```
/design-to-screen ~/Desktop/profile-sketch.png
/design-to-screen https://www.figma.com/design/<file>?node-id=12-34
```

You get a component map to confirm (which existing components each region uses, plus questions about states the design doesn't show), then the view with a preview for each state, compared with the design until it matches.

### /forge

Works a raw idea into settled decisions by asking you questions.

```
/forge let people save favorite stores and get notified about offers nearby
```

You get rounds of numbered questions, each with a recommended answer you accept with "yes", until nothing is left open. Then it offers `/spec`.

### /spec

Writes a feature spec with slices you can build one at a time.

```
/spec                                     # from the /forge conversation
/spec pull to refresh on the orders list  # a well-known feature
/spec docs/audits/2026-12-11-all.md#S2    # a session suggested by /audit
```

You get `docs/specs/<feature>.md`: user stories, the native checklist decided (states, accessibility, languages, iPad…), where tests attach, and numbered slices.

### /implement

Builds one slice or a described change, tests first.

```
/implement docs/specs/favorites.md#1
/implement fix the date format on the receipt screen
```

You get the slice built test-first, compiled, checked on screen for UI work, and reviewed against the spec. The spec's criteria get ticked and the next slice is named. Changes stay uncommitted unless you ask.

When the turn ends, the **gate** checks the changed Swift files: leftover `[DEBUG-` logging, merge-conflict markers, possible hard-coded secrets, your swift-format or SwiftLint findings, and tests that differ only in values (fold them into one `@Test(arguments:)`). It takes about 0.1 seconds and adds nothing to the conversation when everything's clean. Otherwise it sends the agent back with a short list, at most twice. `/design-to-screen` uses the same gate.

- Claude runs it automatically through a hook in the skill. In Codex, the skill runs it as its last step; install with `--with codex-hooks` to have Codex enforce it as a hook (Codex asks you to approve it).
- To add a compile check, put the command in `.agents/gate.json`: `{"build": "xcodebuild -scheme MyApp -destination 'generic/platform=iOS Simulator' -quiet build"}`.
- `./install.sh <repo> --notify` sends a macOS notification when an `/implement` or `/design-to-screen` turn finishes, on your machine only.

### /diagnose

Finds the cause of a bug by reproducing it before forming any theory.

```
/diagnose the app crashes when opening an order from a push notification
/diagnose ~/Downloads/MyApp-2026-12-10.ips
```

You get one command that reproduces the bug, a ranked list of possible causes to check with you, the fix with a regression test, and the temporary logging removed.

### /explain

Explains how part of the app works, with a diagram.

```
/explain where does the orders table show up in the app?
/explain what happens from launch to the first screen?
/explain simpler
/explain app
```

You get a one- or two-sentence answer, a diagram, a numbered walk-through with `file:line`, and the steps it couldn't confirm from the code. `simpler` re-explains in plainer words, `deeper <node>` zooms in, `save` keeps it in `docs/agents/explain/`, and `app` writes `docs/agents/app-map.md`.

### /audit

Reviews the project and writes a prioritized report. It never edits code.

```
/audit
/audit security
/audit Features/Checkout
```

You get `docs/audits/<date>-<scope>.md` with a summary, findings rated by impact, severity, and importance (each with evidence), and suggested sessions. Pick one with `/spec docs/audits/<file>.md#S1`.

### /cleanup

Finds skills, plugins, MCP servers, and hooks that conflict with the kit or don't fit the project.

```
/cleanup
```

You get an inventory (secrets are never printed) and a table of what to remove or disable, who each change affects, and how to undo it. Nothing changes until you approve. `/setup-repo` runs it too.

### /stop-slop

Makes text and screens read as made by people, without changing facts.

```
/stop-slop docs/agents/architecture.md
/stop-slop Features/Onboarding/WelcomeView.swift
/stop-slop ~/Desktop/settings-screenshot.png
```

You get each problem with its exact location and a proposed fix: writing patterns, UI text, or generic visual choices such as card-wrapped sections and fixed font sizes. Files change only after you approve. Other commands also run its writing pass before saving.

### /handoff

Writes a note so another session, agent, or colleague can continue the work.

```
/handoff continue slice 3 of favorites in Codex
```

You get a dated note in your temp folder: the goal, what's done and in progress, decisions, dead ends, and the next command to run. In the new session, say "Read <path> and continue." To hand off to a colleague, send them the file.

### /retro

Looks back at a session and proposes changes so the next one goes better. Run it before you clear the session.

```
/retro
```

You get proposals with the exact file and line: a missing pointer in AGENTS.md, a convention for `docs/agents/`, a lint or CI check instead of another rule, a cheaper command. Only the ones you approve are applied.

### xcode-build

You don't call this one. The agent uses it on its own to build, run tests, and read failures with short output.

## Agent-agnostic layout

| In the app repo | What it is |
|---|---|
| `AGENTS.md` | The instructions, for every agent. Written by `/setup-repo` |
| `CLAUDE.md` | `@AGENTS.md` only |
| `docs/agents/` | Architecture, UI, testing, app map, glossary, saved explanations. Read on demand through pointers in AGENTS.md |
| `docs/specs/`, `docs/audits/` | Specs from `/spec`; reports from `/audit` |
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

`kit/` ships to app repos. `.agents/skills/` (symlinked into `.claude/skills/`) is for working on this repo:

```
/new-kit-skill swift-concurrency help with Swift 6 isolation errors
/update-kit
/update-kit compare https://github.com/<owner>/<skills-repo>
```

`writing-for-agents` loads on its own when you edit skills or AGENTS.md. Run `scripts/check.sh` after any change; it enforces the size budget and smoke-tests install, re-install, private mode, migration, and uninstall.

## Keeping the kit current

Run `/update-kit` in this repo. It runs `scripts/upstream.sh check`, which compares `upstream.json` with the selected Xcode, the upstream repos the kit adapts (only the files it uses), Apple's HIG pages, and the installed Claude Code and Codex. It then proposes each port for your approval, pins what you reviewed, and adds a `CHANGELOG.md` entry. To evaluate a new source, run `/update-kit compare <git-url>`. App repos get the new version when you re-run `./install.sh <repo>` there.

Several kit skills are adapted from [mattpocock/skills](https://github.com/mattpocock/skills) (MIT); see `CREDITS.md`.

## Roadmap ideas

- Swift concurrency skill (Swift 6 migration, isolation errors): the biggest gap in Xcode's set.
- Opt-in format hook: run `swift format` (ships with Xcode) on edited files when the repo has a `.swift-format`.
- Issue tracker option for `/spec` (GitHub, Jira, Linear) instead of local files.
- Decision records (`domain-modeling` from mattpocock/skills) for large apps.
- CI: run `scripts/check.sh` on a macOS runner.
