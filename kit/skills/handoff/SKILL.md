---
name: handoff
description: Write a handoff document so another agent or session (Claude, Codex, a colleague) can continue the work.
disable-model-invocation: true
argument-hint: "What will the next session be used for?"
metadata:
  source: "Adapted from mattpocock/skills handoff (MIT, see LICENSE.md)"
---

# /handoff

Write `$TMPDIR/handoff-<yyyy-mm-dd-hhmm>-<topic>.md` (outside the repo) and print its path.

- Start with the date and time, and tell the next agent that every claim was true then but may have moved on: check branches, files, and specs before acting.
- Point to artifacts instead of copying them: specs in `docs/specs/`, docs, commits, diffs, issues, by path or URL.
- Cover: goal, what's done, what's in progress, decisions and their reasons, open questions, dead ends already tried.
- End with "Next": the command to run first (for example `/implement docs/specs/x.md#3`).
- Redact secrets and personal data.
- Before saving, run the writing pass on the text: `.agents/skills/stop-slop/SKILL.md`, embedded mode.

If the user said what the next session is for, tailor the document to that.
