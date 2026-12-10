---
paths:
  - "**/*.swift"
---

# Swift

- Check the deployment target before picking APIs (Capabilities in AGENTS.md, or build settings).
- Concurrency follows the target's settings. With `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, don't add redundant `@MainActor`; use `@concurrent` or `nonisolated` for off-main work. Prefer async/await and actors over GCD in new code.
- Don't silence concurrency diagnostics with `@unchecked Sendable`, `nonisolated(unsafe)`, or `@preconcurrency` without saying why.
- New tests use Swift Testing (`@Test`, `#expect`) unless the target is XCTest-only.
- No force unwraps or `try!` outside tests and previews.
- Don't reformat or reorder code you aren't changing.
- Views and UI text: follow `.agents/skills/stop-slop/references/ui-visual.md` and `ui-copy.md`.
