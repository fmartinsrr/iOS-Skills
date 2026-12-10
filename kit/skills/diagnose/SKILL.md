---
name: diagnose
description: Diagnose a bug, crash, flaky test, or performance problem in an Apple-platform app. Build a reproducing loop before any theory.
disable-model-invocation: true
argument-hint: "<symptom, crash log, or issue link>"
metadata:
  source: "Adapted from mattpocock/skills diagnosing-bugs (MIT, see LICENSE.md)"
---

# /diagnose

Skip a phase only with a stated reason. Redact secrets in anything you show (`<REDACTED>`).

## 1. Build a feedback loop

**This is the skill.** With one command that goes **red** on this bug, the rest is mechanical. Without it, reading code won't save you. Be creative and persistent.

Ways to build one, roughly in order:

1. **Failing test** at the seam that reaches the bug: `xcodebuild test … -only-testing:Target/Suite/test()`.
2. **UI test** (XCUITest) that drives the flow and asserts the symptom, or Xcode's device-interaction tools if available.
3. **Simulator run**: launch with arguments or a deep link (`xcrun simctl openurl booted <url>`), capture `log stream --predicate 'subsystem == "<bundle id>"'` and `xcrun simctl io booted screenshot`.
4. **Replay captured data**: save the real response, file, or event and feed it through the code path in a test.
5. **Crash log**: symbolicate the `.ips` (Xcode Organizer, or `atos` with the dSYM), then reproduce that path in a test.
6. **Flaky or concurrency bug**: `-test-iterations 100 -run-tests-until-failure`, plus `-enableThreadSanitizer YES` or `-enableAddressSanitizer YES`. Raise the reproduction rate until it's debuggable.
7. **Performance**: measure a baseline first. xctrace (Time Profiler, Hangs, Allocations; see the xctrace skill) or timing in a test.
8. **Regression between two known states**: `git bisect run <test command>`.
9. **Human in the loop** (last resort): give the user exact steps to reproduce on a device while you capture logs.

Tighten the loop: faster (narrow test scope, skip unrelated setup), sharper (assert the exact symptom, not "didn't crash"), deterministic (fixed dates, seeded randomness, no network).

Can't build a loop: stop, list what you tried, and ask for access to a reproducing environment, a captured artifact (log, crash report, screen recording with timestamps), or permission to add temporary logging.

**Done when** you can name one command, already run with its output shown, that reproduces the user's exact symptom, gives the same verdict every run, and finishes in seconds.

## 2. Reproduce and minimize

Confirm the loop shows the user's symptom, not a nearby failure. Then cut inputs, steps, and setup one at a time, re-running after each cut, until every remaining piece is needed for the failure.

## 3. Hypothesize

List 3–5 ranked hypotheses, each falsifiable: "If X is the cause, changing Y makes the bug disappear." Show the list to the user before testing; they often re-rank it instantly. Don't block if they're away.

## 4. Instrument

Each probe tests one hypothesis; change one variable at a time. Prefer LLDB breakpoints. Otherwise targeted logs tagged with a unique prefix (`[DEBUG-a4f2]`) so cleanup is one grep. Performance: measure, don't log.

## 5. Fix with a regression test

Write the regression test before the fix, at a seam that exercises the real bug pattern. Watch it fail, fix, watch it pass, then re-run the original loop. No correct seam exists: say so; that's an architecture finding.

## 6. Clean up

- [ ] Original loop no longer reproduces
- [ ] Regression test passes, or the missing seam is noted
- [ ] `[DEBUG-` instrumentation removed (grep it)
- [ ] Throwaway harnesses deleted
- [ ] The confirmed cause is stated for the commit message
