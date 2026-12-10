---
name: cleanup
description: Find skills, plugins, MCP servers, hooks, and instructions that conflict with the kit, duplicate it, are obsolete or broken, or don't fit this project, and propose removals or per-project disables.
disable-model-invocation: true
---

# /cleanup

Keep the agent setup this repo sees lean and consistent: keep what helps this project; remove or disable what conflicts, duplicates, is obsolete, is broken, or doesn't fit. Nothing changes without approval.

## 1. Inventory

From the repo root: `bash .agents/skills/cleanup/scripts/inventory.sh`

It lists skills (project, user, plugin), plugins, MCP servers, hooks, overrides, instruction files, and the context each costs. It's read-only and prints no secrets. Don't open config files to read their values.

## 2. Know what the project needs

Read AGENTS.md (Capabilities, Start here) and `.agents/apple-kit.json` (kit skills, groups, and kit skills it had to skip). No Capabilities yet: check targets and imports with setup-repo's `references/capabilities.md`.

## 3. Classify

Check every item that isn't the kit's against [criteria.md](references/criteria.md): Conflict, Duplicate, Obsolete, Broken, Not a fit, or Keep.

- Read a skill's SKILL.md before calling it a conflict or duplicate; names mislead.
- When fit depends on plans (a Figma MCP server before design work starts, an issue-tracker plugin), ask instead of guessing.
- Built-in and managed items are never candidates.

## 4. Propose

One table with a row per item to change:

| # | Item | Where | Category and reason | Action | Affects | Undo |

- Pick the action from "Actions by scope" in criteria.md. Prefer disabling over removing, and this project over every project.
- "Affects": you only (`.claude/settings.local.json`), the team (committed files), or every project (user level).
- User-level and org-synced items: never change them from here. Give the exact command and say it affects every project.

Recommend applying all rows, worded so "yes" accepts; the user can also answer with row numbers.

## 5. Apply and verify

Apply only the approved rows. Re-run the inventory and show the context estimate before and after. Tell the user to restart the agent session so it reloads skills, plugins, and MCP servers.
