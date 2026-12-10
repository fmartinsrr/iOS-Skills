---
name: init-claude-md
description: Create or tighten this repo's CLAUDE.md for an Apple-platform project.
disable-model-invocation: true
---

# /init-claude-md

Goal: a CLAUDE.md under 60 lines that holds only what Claude can't quickly infer from the code. Every line is loaded in every session.

## 1. Inspect (read-only, skim; don't read every file)
- Project type: `*.xcworkspace`, `*.xcodeproj`, `Package.swift`, `project.yml` (XcodeGen), `Project.swift` (Tuist), `Podfile`.
- Schemes: `xcodebuild -list -json`. Pick the app scheme and the test scheme.
- Platforms and language settings:
  `grep -hoE '(IPHONEOS|MACOSX|WATCHOS|XROS)_DEPLOYMENT_TARGET = [^;]+|SWIFT_VERSION = [^;]+|SWIFT_DEFAULT_ACTOR_ISOLATION = [^;]+|SWIFT_STRICT_CONCURRENCY = [^;]+|TARGETED_DEVICE_FAMILY = [^;]+' */project.pbxproj | sort -u`
- New files: `grep -c PBXFileSystemSynchronizedRootGroup */project.pbxproj`. Above 0 means folders sync and new files are picked up; otherwise new files must be added to the project.
- Tooling: `.swiftlint.yml`, `.swiftformat`, `.swift-format`, `fastlane/`, `.github/workflows/`, `ci_scripts/` (Xcode Cloud), `Makefile`, `mise.toml`.
- Architecture: top-level folders, local packages, and 3–5 representative files for patterns (state, navigation, DI, networking, persistence).

## 2. Verify
Run the build command, and one fast test if cheap, following the xcode-build skill. Only write commands that worked.

## 3. Write
- If CLAUDE.md exists, show the tightened version as a diff and ask before replacing. Keep human-written rules.
- If AGENTS.md exists (shared with other agents), put shared facts there and make CLAUDE.md `@AGENTS.md` plus Claude-only lines.
- Don't include: generic advice Claude already knows, per-file listings, anything already in `.claude/rules/`, or long docs (link to them instead).

Template (drop empty sections):

```markdown
# <App>

<One line: what it is.> <Platforms + minimum versions>. Swift <version>, <default isolation / strict concurrency>. Xcode <major>.

## Commands
- Build: `<command>`
- Test: `<command>`
- One test: `<command>`
- Lint/format: `<command>`

## Layout
- `<Folder>/`: <purpose>

## Conventions
- <architecture and state management>
- <navigation, DI, networking, persistence choices>

## Gotchas
- <non-obvious traps: generated code, required env, schemes, adding files to the project, secrets>
```
