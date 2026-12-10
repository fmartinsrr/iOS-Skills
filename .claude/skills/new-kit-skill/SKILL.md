---
name: new-kit-skill
description: Add a skill or rule to kit/ that fits the context budget.
disable-model-invocation: true
argument-hint: "<name> <what it should help with>"
---

# /new-kit-skill

1. Check it isn't covered already: `./install.sh --list` (Xcode skills) and `kit/`. If an Xcode skill covers it, add or regroup it in `xcode-skills.conf` instead and stop.
2. Pick the cheapest form:
   - ≤ 3 lines, relevant whenever Swift is edited → bullet in `kit/rules/swift.md`.
   - Short guidance for a file type (tests, `.xcstrings`, `.pbxproj`) → `kit/rules/<topic>.md` with `paths:`.
   - Knowledge or procedure needed sometimes → `kit/skills/<name>/SKILL.md`.
   - Only run when the user asks → same, plus `disable-model-invocation: true`.
3. Write it:
   - `name` matches the folder. `description` ≤ 300 chars on one line: what it does, then "Use when …".
   - SKILL.md ≤ 150 lines; put detail in `references/*.md` and link it.
   - Only what Claude wouldn't do right on its own. No generic advice.
   - Verify every command against the installed Xcode before writing it down.
4. Run `scripts/check.sh` and fix anything it reports.
5. If it's user-facing, add a line to the kit table in README.md.
