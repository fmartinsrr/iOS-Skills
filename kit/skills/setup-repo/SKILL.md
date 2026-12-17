---
name: setup-repo
description: First-session setup. Drafts agent docs from the code, reconciles them with existing docs, confirms capabilities, and cleans up conflicting agent setup.
disable-model-invocation: true
argument-hint: "[extensive | balanced | quick]"
---

# /setup-repo

Run once per repo; re-run to refresh. It produces:

- `AGENTS.md`: the single source of agent instructions, for every agent. At most 60 lines, loaded in every session, so facts and pointers only.
- `CLAUDE.md`: exactly `@AGENTS.md`, plus Claude-only lines if any are truly needed.
- `docs/agents/architecture.md`, `ui.md`, `testing.md`: read on demand through pointers in AGENTS.md. Only the ones this repo has something to say about.
- Existing docs reconciled: still-true knowledge carried over; outdated or conflicting docs changed only with approval.
- The Xcode skill groups that match the app's confirmed capabilities.
- A cleaner agent setup: skills, plugins, MCP servers, and hooks that conflict with the kit or don't fit get removed or disabled.

## Mode

The argument sets how much the skill relies on existing docs and how deeply it inspects the code. Say the mode in your first message. With no existing docs, every mode runs as extensive.

**Extensive** (default): existing docs stay closed until step 5. Steps 1–4 use code, project files, and commands only; don't open README, `docs/`, AGENTS.md, CLAUDE.md, CONTRIBUTING.md, or other instruction files. Anything known from instructions loaded at session start is unverified until code or a command confirms it. When your tool supports subagents, run steps 1 and 4 in a fresh one under this rule.

**Balanced**: read the existing docs first and use them as a map. Step 1 still covers every item, checking each claim the docs make and investigating what they leave out. Drafts may reuse the docs' content, but every fact in them is checked against the code.

**Quick**: the existing docs are the primary source. Step 1 shrinks to:
- A mechanical check that every path, scheme, target, and command the docs name still exists or runs, and that versions match the build settings.
- Code inspection only where the docs are unclear, questionable, contradictory, or silent on a section the templates need.

Facts from the docs that weren't checked are carried over as they are and listed as unverified in step 9.

Steps 2, 3, 6, 7, and 8 are the same in every mode. In particular, nothing in an existing doc changes without approval.

## 1. Inspect the code (skim; don't read every file)

Scope depends on the mode (above).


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

## 3. Verify

Run the build and one fast test, following `.agents/skills/xcode-build/SKILL.md`. Record only commands that worked.

## 4. Draft from the code

Draft AGENTS.md, CLAUDE.md, and the `docs/agents/` files from [templates.md](references/templates.md). Extensive: only from steps 1–3, every fact with evidence (a path, a symbol, or a command you ran). Balanced: from the docs and the code, every fact checked. Quick: from the docs, with the checked facts corrected. Write the drafts outside the repo, in `$TMPDIR/setup-repo-<repo name>/` with the same layout, until they're approved.

## 5. Reconcile with existing docs

Follow [existing-docs.md](references/existing-docs.md) to carry over still-true knowledge the drafts lack and list what's outdated or conflicting, with evidence. Extensive opens the docs here for the first time. Balanced and quick have read them already, so this step collects what the checks found. No existing docs: skip.

## 6. Existing agent setup

Follow steps 1–3 of `.agents/skills/cleanup/SKILL.md` (inventory, needs, classify), using the capabilities from step 2.

## 7. Approve

Run the writing pass on the drafts (`.agents/skills/stop-slop/SKILL.md`, embedded mode). Then present, in one message:

1. The drafts, as diffs where files exist.
2. Knowledge carried over from existing docs, each with its source.
3. Outdated and conflicting docs, each with evidence and the proposed change or removal.
4. The skill-group change (`--with` / `--without`).
5. The cleanup table.

Ask in one numbered round, each question with a recommended answer worded so "yes" accepts. Include each change to or removal of existing docs, and, if the user wants to keep existing docs, how (archive or merge; see existing-docs.md). Nothing in the repo changes before this approval.

## 8. Apply

- Write the approved drafts and carry out the approved doc decisions as existing-docs.md describes.
- Apply the approved cleanup rows (step 5 of the cleanup skill).
- Run the approved group change with the installer path from `.agents/apple-kit.local.json`: `"<install>" . --with <groups> --without <groups>`. It's remembered for later updates. No local file (the kit isn't installed on this machine): print the command for the user instead. Claude Code picks up new skills right away; other agents may need a restart.

## 9. Finish

List the mode used, the files written, moved, or removed, the skill groups changed, and what was removed or disabled. In quick mode, also list the carried-over facts that weren't checked, and suggest `/setup-repo balanced` if many were. Re-run `/cleanup` whenever new tools or plugins are added. Docs grow over time: `/implement`, `/design-to-screen`, and `/retro` add to them. Offer to create the app map (`docs/agents/app-map.md`) if it doesn't exist; on yes, read `.agents/skills/explain/SKILL.md` and follow it with `app`.
