---
name: implement
description: Implement a spec slice or a described change. Tests first at agreed seams, then build, verify, and review against the spec.
disable-model-invocation: true
argument-hint: "<docs/specs/x.md#N> or a description"
hooks:
  Stop:
    - hooks:
        - type: command
          command: 'bash "$CLAUDE_PROJECT_DIR/.agents/skills/implement/scripts/gate.sh" --hook'
          timeout: 120
metadata:
  source: "Adapted from mattpocock/skills implement, tdd, and code-review (MIT, see LICENSE.md)"
---

# /implement

## 1. Load

- Spec path, optionally with `#N` for a slice: read the spec and state the slice title. Without a slice, take the first one whose blockers are done.
- No spec: restate the task in 2–3 lines and confirm it.
- Read the AGENTS.md pointers for the area: architecture, ui, testing, app map, glossary.
- Big slices: one per session. The spec carries the context into the next session.

## 2. Seams

Use the spec's seams. None yet: propose them, one line each on what the seam catches and misses, and confirm before writing tests.

## 3. Red, then green, one behavior at a time

- Write one failing test at a seam, run only that test, and see it fail for the expected reason.
- Write the least code that passes it, run it, then take the next behavior.
- Follow [testing.md](references/testing.md) for what makes a test worth keeping.
- Views: follow `.agents/skills/stop-slop/references/ui-visual.md` and `ui-copy.md` from the first draft. No layout unit tests. Add `#Preview`s for each state the spec names (default, empty, loading, error) and each variant AGENTS.md Capabilities require (dark mode, largest Dynamic Type, iPad, right-to-left).
- Compile often with the xcode-build skill. Fix warnings you introduce.

## 4. Verify

- Run the affected test targets once at the end.
- UI changes: look at the result. Use an Xcode preview or device tool if one is available; otherwise run on a simulator and `xcrun simctl io booted screenshot <path>`. Compare with the spec or sketch.
- Check each acceptance criterion with evidence: a test name, a screenshot, a command output.

## 5. Review against the spec

Diff since you started (`git diff`, plus untracked files). Report in a few lines:

- Spec requirements missing or partial
- Behavior nobody asked for
- Requirements that look implemented but wrong
- Breaks of AGENTS.md, docs/agents/, or `.agents/rules/` conventions
- Code slop from [code-slop.md](references/code-slop.md): comments that restate code, defensive checks with no threat, speculative abstractions, leftovers

Fix what's in scope. When your tool supports subagents, run this review in a fresh one with only the diff and the spec.

## 6. Wrap up

- Tick the slice's criteria in the spec and note decisions made along the way.
- New reusable component or token: add it to `docs/agents/ui.md`. New pattern: `docs/agents/architecture.md`.
- Gate: in Claude, `scripts/gate.sh` runs on its own when the turn ends and sends you back if it finds problems. In other agents, run `bash .agents/skills/implement/scripts/gate.sh` yourself and fix what it reports.
- Leave changes uncommitted unless the user asked for commits. Commit messages and PR descriptions get the writing pass (`.agents/skills/stop-slop/SKILL.md`, embedded mode). Name the next unblocked slice and how to start it: in a fresh session, `/implement <spec>#<n>`; or here, if the user says so, by following this skill again for that slice.
