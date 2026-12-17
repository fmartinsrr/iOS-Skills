---
name: spec
description: Turn the conversation, an idea, or a well-known feature into a spec with slices in docs/specs/.
disable-model-invocation: true
argument-hint: "<feature, description, or docs/audits/<file>.md#S<n>>"
metadata:
  source: "Adapted from mattpocock/skills to-spec and to-tickets (MIT, see LICENSE.md)"
---

# /spec

Write `docs/specs/<feature-slug>.md` from what is already known. Synthesize; interview only to close gaps.

## 1. Gather

- Use the conversation: a `/forge` session, a description, a sketch, a ticket the user pasted.
- Audit session (`docs/audits/<file>.md#S<n>`): start from that session and its findings: recommendation, risks, acceptance criteria, suggested tests. Keep the finding IDs in Notes, and treat the findings' Potential risks as constraints.
- Read the AGENTS.md pointers for the area (architecture, ui, testing, app map) and similar existing features. Use the project's names for things and the terms in `docs/agents/glossary.md`.
- Well-known feature (search, onboarding, settings, login, paywall, pull to refresh): start from Apple's platform conventions and the app's existing patterns; ask only about deviations.
- Open decisions left: ask them in one round. Number each question, give your recommended answer, word it so "yes" accepts. Look up facts yourself.

## 2. Seams

Pick where tests attach. Prefer existing seams and the highest level that reaches the behavior (view model, service, reducer), not views. Fewer is better; one is ideal. Confirm with the user.

## 3. Slices

Split the work into tracer-bullet slices: each a narrow end-to-end path (model → logic → UI → test) that builds and can be verified on its own, sized for one session. Prefactoring goes first. Give each slice its blockers.

## 4. Write

Fill the template. Work through every item in [native-checklist.md](references/native-checklist.md) for the Platform section, starting from the Capabilities in AGENTS.md: what they require is mandatory, what they rule out is N/A. Decide the rest, or mark them N/A with a reason. No file paths or code, except a prototype snippet that pins a decision (state machine, model shape).

```markdown
# <Feature>
Status: draft

## Problem
From the user's perspective.

## Solution
From the user's perspective.

## User stories
1. As a <user>, I want <capability>, so that <benefit>.
(Extensive: cover edge cases and every state.)

## Design
Screens and their states. Link sketches or Figma. Name the ui.md components to reuse.

## Implementation decisions
Modules touched, interfaces, data model and migration, API contracts, navigation, concurrency and isolation.

## Platform
Checklist decisions.

## Testing
Seams, what each test proves, similar tests in the codebase.

## Slices
1. <Title>. Blocked by: none.
   Delivers: <behavior the user can see or a test can prove>
   - [ ] <acceptance criterion>

## Out of scope

## Notes
```

Before saving, run the writing pass on the text: `.agents/skills/stop-slop/SKILL.md`, embedded mode.

## 5. Hand over

Print the path and set `Status: ready` once the user approves the spec. Then offer the first slice. Slices go best in a fresh session, where the user types `/implement docs/specs/<slug>.md#1`. If they'd rather continue here, read `.agents/skills/implement/SKILL.md` and follow it for that slice.
