# Reconciling existing docs

In extensive mode, the drafts from step 4 come from the code, and existing docs are evidence to check, not a source to copy. In balanced and quick modes the docs fed the drafts, so the classification below records what checking them found. The approval rules apply in every mode.

## Which docs

AGENTS.md (root and nested), CLAUDE.md, `.claude/CLAUDE.md`, README.md, CONTRIBUTING.md, everything in `docs/` (including `docs/agents/`, ADRs, and in-repo wikis), `.cursor/rules/`, `.cursorrules`, `.github/copilot-instructions.md`, `.windsurfrules`.

Out of scope: `CLAUDE.local.md` (personal), code comments, CHANGELOG and license files, generated API docs, `docs/specs/` and `docs/audits/` (kit outputs), `docs/agents/explain/` (`/explain` checks those itself).

## Classify every claim

Split each doc into claims: a command, a path, a rule, a fact about the code, a reason, a convention. Then classify each one. In quick mode, claims you didn't check are "not checked": carry them over unchanged and list them in the summary.

- **Covered**: the draft already says it. Nothing to do.
- **Missing, still true**: the code or a command confirms it, and the draft lacks it. Carry it into the right draft file.
- **Missing, not checkable in code**: team conventions, business rules, reasons behind decisions, process (reviews, releases), external systems. Carry it over when it's plausible and useful to agents; mark it "unverified, from <file>" so the user confirms it.
- **Outdated**: the code contradicts it, or it refers to things that no longer exist: files, schemes, targets, commands that fail, removed dependencies, old deployment targets.
- **Conflicting**: two docs disagree, or a doc disagrees with the draft. Say which side the code supports.
- **Not for agents**: marketing, screenshots, prose written for people. Leave it alone; it isn't a finding.

Carry over only what an agent would otherwise get wrong or spend time finding. Drop trivia, repeats, and anything one lookup answers.

ADRs and changelogs are history, never "outdated". At most, a superseded ADR gets a "Superseded by …" note, with approval.

## What to present

- **Carried over**: the item, its source `file:line`, and the draft file it goes into.
- **Outdated or conflicting**: the claim, its `file:line`, the evidence (a code path or command output), and the proposed action: correct the text, remove the passage, or remove the file.

Ask before changing or removing anything in an existing doc. The user can approve item by item or all at once.

## If the user wants to keep the existing docs

Ask which they prefer:

1. **Archive**: move outdated docs to `docs/outdated/`, keeping their relative paths (`git mv` for tracked files), and add one line at the top: "Outdated since <yyyy-mm-dd>. Current: <new doc>." AGENTS.md never points into `docs/outdated/`.
2. **Merge into the existing structure**: keep their files and layout as the main docs. Apply the corrections and the new findings to those files in place, and point AGENTS.md at them instead of creating overlapping `docs/agents/` files. AGENTS.md and the CLAUDE.md pointer are still written.

## Applying

- Tracked files: change, `git mv`, or `git rm`, so history keeps the old version.
- Untracked files to remove: move them to `.agents/backup/<yyyy-mm-dd>/` instead of deleting.
- Private mode (`mode: private` in `.agents/apple-kit.json`): edits to tracked docs show up in git. Say so before applying.
- Afterwards, re-read AGENTS.md, `docs/agents/`, and the kept docs together: no contradictions left between them.
