---
name: new-kit-skill
description: Add a skill or rule to kit/ that fits the context budget.
disable-model-invocation: true
argument-hint: "<name> <what it should help with>"
---

# /new-kit-skill

Write it following `.agents/skills/writing-for-agents/SKILL.md`.

1. Check it isn't covered already: `./install.sh --list` (Xcode skills) and `kit/`. If an Xcode skill covers it, add or regroup it in `xcode-skills.conf` instead and stop.
2. Pick the cheapest form:
   - ≤ 3 lines, relevant whenever Swift is edited → bullet in `kit/rules/swift.md`.
   - Short guidance for a file type (tests, `.xcstrings`, `.pbxproj`) → `kit/rules/<topic>.md` with `paths:`.
   - A step in an existing flow (spec, implement, design-to-screen) → extend that skill or its `references/`.
   - Only run when the user asks → `kit/skills/<name>/` with `disable-model-invocation: true` and `agents/openai.yaml` (`allow_implicit_invocation: false`).
   - The agent must reach it on its own → model-invoked skill. Rare: its description costs context in every session.
3. Write it:
   - `name` matches the folder. `description` ≤ 300 chars on one line.
   - SKILL.md ≤ 150 lines; detail goes in `references/*.md`, linked from SKILL.md.
   - Agent-neutral wording: refer to files by path, "subagent when your tool has one", no Claude-only tools.
   - Verify every command against the installed Xcode before writing it down.
   - Adapted from another repo: keep its license as `LICENSE.md` in the folder, add `metadata.source`, list it in `CREDITS.md`, and add the repo, pinned commit, and file `map` to `upstream.json`.
4. New flow entry point: add it to the "Start here" block in `kit/skills/setup-repo/references/templates.md`. Hand-overs to another kit skill: offer the next step, and on yes read and follow `.agents/skills/<next>/SKILL.md`. User-invoked skills can't be called as tools.
5. Run `scripts/check.sh` and fix anything it reports. Update README.md if users see it, and add a `CHANGELOG.md` line.
