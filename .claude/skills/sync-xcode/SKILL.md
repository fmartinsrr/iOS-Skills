---
name: sync-xcode
description: Update xcode-skills.conf after an Xcode update adds, renames, or removes Xcode skills.
disable-model-invocation: true
---

# /sync-xcode

1. Run `./install.sh --list`. Look at "Not in xcode-skills.conf" and "Catalog patterns matching nothing".
2. For each new skill, read its SKILL.md frontmatter and size (`xcrun agent plugin path --plugin-format claude` → `skills/<name>/`), then assign a group:
   - `default` only if almost every Apple app repo benefits and the description is short. Keep default at 2–4 skills.
   - A detected group (`ios`, `ipad`, `macos`, `swiftui`, `intents`, `ai`) if it's specific to one.
   - Otherwise an opt-in group. Reuse one before adding a new one.
3. Remove or fix patterns that match nothing. Prefer globs for versioned names (`swiftui-whats-new-*`).
4. If a new detected group is needed, add its detection to `detect_groups` in install.sh.
5. Run `scripts/check.sh`. Report changes as: added / moved / removed, one line each.
