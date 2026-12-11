---
name: setup-repo
description: First-session setup. Confirms capabilities, cleans up conflicting agent setup, and writes AGENTS.md, a CLAUDE.md pointer, and docs/agents/.
disable-model-invocation: true
---

# /setup-repo

Run once per repo; re-run to refresh. It produces:

- `AGENTS.md`: the single source of agent instructions, for every agent. At most 60 lines, loaded in every session, so facts and pointers only.
- `CLAUDE.md`: exactly `@AGENTS.md`, plus Claude-only lines if any are truly needed.
- `docs/agents/architecture.md`, `ui.md`, `testing.md`: read on demand through pointers in AGENTS.md. Write only the ones this repo has something to say about. At most 80 lines each.
- The Xcode skill groups that match the app's confirmed capabilities.
- A cleaner agent setup: skills, plugins, MCP servers, and hooks that conflict with the kit or don't fit the project get removed or disabled.

## 1. Inspect (read-only; skim, don't read every file)

- Existing instructions: AGENTS.md, CLAUDE.md, CONTRIBUTING.md, `.cursor/rules`, `.github/copilot-instructions.md`, docs/. Their human-written rules carry over.
- Project: `*.xcworkspace`, `*.xcodeproj`, `Package.swift`, `project.yml` (XcodeGen), `Project.swift` (Tuist), `Podfile`. Schemes: `xcodebuild -list -json`.
- Settings: `grep -hoE '(IPHONEOS|MACOSX|WATCHOS|XROS)_DEPLOYMENT_TARGET = [^;]+|SWIFT_VERSION = [^;]+|SWIFT_DEFAULT_ACTOR_ISOLATION = [^;]+|SWIFT_STRICT_CONCURRENCY = [^;]+|TARGETED_DEVICE_FAMILY = [^;]+' */project.pbxproj | sort -u`
- New files: `grep -c PBXFileSystemSynchronizedRootGroup */project.pbxproj` above 0 means folders sync; otherwise new files must be added to the project.
- Tooling: `.swiftlint.yml`, `.swiftformat`, `.swift-format`, `fastlane/`, `.github/workflows/`, `ci_scripts/` (Xcode Cloud), `Makefile`, `mise.toml`.
- Architecture: modules, local packages, and 3–5 representative files for state, navigation, DI, networking, persistence.
- UI: design tokens (color/font/spacing extensions, asset catalog colors, a Theme or DesignSystem module), reusable components, screen structure, previews and sample data.
- Tests: targets, frameworks (Swift Testing, XCTest, snapshot libraries), fakes and where they live, how dependencies get injected.

## 2. Capabilities

Follow [capabilities.md](references/capabilities.md): gather the evidence, then ask one round. Number each question, state the evidence, give your recommended answer, and word it so "yes" accepts. Cover platforms and devices, accessibility level, languages, appearance, integrations planned soon, and whether to use Xcode MCP.

From the answers, work out the Xcode skill groups to add or drop. Compare with `groups` in `.agents/apple-kit.json`.

## 3. Existing agent setup

Follow steps 1–3 of `.agents/skills/cleanup/SKILL.md` (inventory, needs, classify), using the capabilities from step 2. Its proposals join the approval in step 5.

## 4. Verify

Run the build and one fast test, following `.agents/skills/xcode-build/SKILL.md`. Record only commands that worked.

## 5. Draft, confirm, write

Run the writing pass on the drafts first (`.agents/skills/stop-slop/SKILL.md`, embedded mode). Show the drafts (diffs for files that exist), the skill-group change (`--with` / `--without`), and the cleanup table, then wait for one approval. The user can approve all of it or name what to leave out.

- CLAUDE.md has content and AGENTS.md doesn't exist: move the content into AGENTS.md; CLAUDE.md becomes the pointer.
- Keep facts an agent can't get with one quick lookup: unwritten conventions, reasons, gotchas. Leave out generic advice, per-file listings, and anything the project files already state.

### AGENTS.md

```markdown
# <App>

<One line: what it is.> Swift <version>, <default isolation / strict concurrency>. Xcode <major>.

## Capabilities
- <confirmed in step 2; format in references/capabilities.md>

## Start here
- Design sketch or screenshot → `/design-to-screen` (`.agents/skills/design-to-screen/SKILL.md`)
- New idea → `/forge`, then `/spec`, then `/implement`
- Well-known feature (search, onboarding, settings…) → `/spec`, then `/implement`
- Bug, crash, or slowness → `/diagnose` (`.agents/skills/diagnose/SKILL.md`)
- Project health review → `/audit`; reports go in `docs/audits/`
- Agent setup check (conflicting or unneeded skills, MCP servers, hooks) → `/cleanup`
- Text or UI that reads as generated → `/stop-slop`
- How something works or flows (data, screens, launch) → `/explain` (`.agents/skills/explain/SKILL.md`)
- Specs live in `docs/specs/`.

## Commands
- Build: `<command>`
- Test: `<command>`
- One test: `<command>`
- Lint/format: `<command>`

## Read when relevant
- Before adding a feature or module: `docs/agents/architecture.md`
- Before building UI: `docs/agents/ui.md`
- Before writing tests: `docs/agents/testing.md`
- Before editing Swift: `.agents/rules/swift.md`
- App cycle (launch, screens, features, data): `docs/agents/app-map.md`
- Project terms: `docs/agents/glossary.md`

## Gotchas
- <non-obvious traps: generated code, required env, adding files to the project, secrets>
```

### docs/agents/architecture.md
- Modules, targets, and packages: what each owns and who may import whom.
- Data flow: state, navigation, DI, networking, persistence, each with one example file path.
- Where a new feature goes: folders and the files a typical feature adds.

### docs/agents/ui.md
- Design tokens: the API to use (`Color.brand.primary`, `.font(.app.title)`, spacing constants), not raw values.
- Reusable components: path and when to use each.
- Screen pattern: view and state split, loading/empty/error views, navigation API.
- Previews: required states and sample-data helpers. Accessibility baseline.

### docs/agents/testing.md
- Test targets and what each covers; framework; snapshot tests if any.
- Seams: where tests attach (view models, services, reducers) and how dependencies are faked.
- Fixtures and sample data; how to run one test.

## 6. Apply skills and cleanup

Apply the approved cleanup rows (step 5 of the cleanup skill). Then run the approved group change with the installer path from `.agents/apple-kit.local.json`: `"<install>" . --with <groups> --without <groups>`. It's remembered for later updates. No local file (the kit isn't installed on this machine): print the command for the user instead.

Claude Code picks up new skills right away; other agents may need a restart.

## 7. Finish

List the files written, the skill groups changed, and what was removed or disabled. Re-run `/cleanup` whenever new tools or plugins are added. Docs grow over time: `/implement`, `/design-to-screen`, and `/retro` add to them. Offer `/explain app` to create `docs/agents/app-map.md` if it doesn't exist. Leave the app-map and glossary pointers out of AGENTS.md until those files exist.
