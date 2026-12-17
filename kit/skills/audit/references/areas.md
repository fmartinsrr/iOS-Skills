# Audit areas

Audit an area only when it applies to the project and its Capabilities. Search hits are leads, not findings: open each one and confirm it in context. `S` is the scheme; `<sim>` is an existing simulator (see the xcode-build skill).

## Architecture
- Look for: UI reaching into networking or persistence directly, types with many unrelated responsibilities, tangled or cyclic module dependencies, business logic inside views, singletons that block testing.
- Evidence: target and package dependencies (project.pbxproj, `swift package show-dependencies`); largest files:
  `find . -name '*.swift' -not -path './.build/*' -not -path './Pods/*' -print0 | xargs -0 wc -l | sort -rn | head -20`
- Sources: `docs/agents/architecture.md`, `docs/adr/`.

## Code quality
- Look for: duplicated logic, long functions, unclear names, dead code, several patterns for one job (two networking styles, three DI approaches), clusters of TODO and FIXME.
- Evidence: `grep -rnE 'TODO|FIXME|HACK' --include='*.swift' . | wc -l`; configured linters (`swiftlint`, `swift format lint -r .`).
- Sources: `.agents/rules/swift.md`, lint configuration.

## Apple best practices
- Look for: deprecated APIs, `ObservableObject` where `@Observable` fits the deployment target, GCD where structured concurrency fits, SwiftUI and UIKit anti-patterns, XCTest where Swift Testing fits, platform conventions skipped.
- Evidence: deprecation warnings from the build (see Build and tooling).
- Sources: swiftui-specialist, swiftui-whats-new-*, modernize-tests, app-intents-*, localization, app-resizability, when installed.

## Performance
- Look for: heavy work on the main actor (decoding, image processing, file I/O), long lists that aren't lazy, needless view updates (large observable objects, unstable `ForEach` identity), unbounded caches, formatters created repeatedly, synchronous work at launch.
- Evidence: code references. Profile with xctrace (Time Profiler, Hangs) only if the user agrees to a profiling run.
- Sources: xctrace, swiftui-specialist.

## Stability and reliability
- Look for: force unwraps, `try!`, and `as!` in production code; `fatalError` on recoverable paths; swallowed errors (empty `catch`, `try?` hiding failures); data races and concurrency warnings; retain cycles in closures, delegates, timers, and tasks; state that can become inconsistent; missing task cancellation.
- Evidence: `grep -rnE 'try!|as!|fatalError\(|[A-Za-z0-9_)\]]!\.' --include='*.swift' --exclude-dir=Tests --exclude-dir=.build . | head -40`; concurrency warnings from the build; `xcodebuild analyze` results.
- Sources: `.agents/rules/swift.md`.

## Security and privacy
- Look for: secrets in source, plists, or xcconfig files; sensitive data in UserDefaults or plain files instead of the Keychain; `NSAllowsArbitraryLoads`; personal data in logs; missing `PrivacyInfo.xcprivacy` or missing required-reason API entries (UserDefaults, file timestamps, disk space, system boot time); vague permission strings; token storage and refresh.
- Evidence (report `path:line` only, never the value):
  `grep -rnEi '(api[_-]?key|secret|token|password)[[:space:]]*[:=][[:space:]]*"[^"]{8,}' --include='*.swift' --include='*.plist' --include='*.xcconfig' --exclude-dir=.build --exclude-dir=Pods . | cut -d: -f1,2`
  `find . -name PrivacyInfo.xcprivacy -not -path './.build/*'` and `grep -rln NSAllowsArbitraryLoads --exclude-dir=.build .`
- Sources: audit-xcode-security-settings (build hardening), adopt-c-bounds-safety (C code), when installed.

## User experience
- Look for: missing loading, empty, or error states; navigation dead ends; inconsistent components; departures from the Human Interface Guidelines; gestures without alternatives; accessibility gaps (labels, Dynamic Type clipping, fixed font sizes, contrast); hard-coded strings in a localized app.
- Evidence: code references. Screenshots only if the user agrees to run the app.
- Sources: `docs/agents/ui.md`, accessibility-*, localization, app-resizability, when installed.

## Compatibility
- Look for: APIs newer than the deployment target without `#available`; deployment targets that differ across targets without reason; device families or orientations that contradict Capabilities.
- Evidence: build settings; availability warnings.
- Sources: AGENTS.md Capabilities, swiftui-whats-new-*.

## Testing
- Look for: critical logic without tests (payments, auth, persistence, sync), flaky tests (sleeps, real network, shared state), tests coupled to implementation, no coverage of the main user journey, test targets missing from the scheme or CI.
- Evidence: run tests with coverage, then read per-target coverage. Coverage is a hint: weigh it against what the code does.
  `R="$TMPDIR/audit-$(date +%s).xcresult"`
  `xcodebuild test -scheme S -destination '<sim>' -enableCodeCoverage YES -resultBundlePath "$R" -quiet 2>&1 | tail -20`
  `xcrun xccov view --report --only-targets "$R"`
- Near-duplicate tests (same body, different values; candidates for one `@Test(arguments:)`):
  `python3 -I .agents/skills/implement/scripts/dup_tests.py --all .`
  Weigh the run time they add as well as their count. Slowest tests: per-test durations in `xcrun xcresulttool get test-results tests --path "$R" --compact`.
- Sources: `docs/agents/testing.md`, implement's `references/testing.md`, modernize-tests.

## Dependencies
- Look for: outdated or abandoned packages, packages pinned to a branch or revision, overlapping libraries for one job, a heavy dependency used for one function, license concerns. Suggest replacing a dependency manager only for a concrete benefit.
- Evidence: `find . -name Package.resolved -not -path './.build/*' -print0 | xargs -0 jq -r '(.pins // .object.pins)[] | "\(.identity // .package) \(.state.version // .state.branch // .state.revision)"'`; Podfile.lock, Cartfile.resolved. Latest version, with network approval only: `git ls-remote --tags --refs <url> | awk -F/ '{print $NF}' | sort -V | tail -1`
- Sources: AGENTS.md, `docs/adr/`.

## Build and tooling
- Look for: many warnings, analyzer issues, no CI, no lint or format check, warnings not treated as errors in CI.
- Evidence:
  `xcodebuild -scheme S -destination 'generic/platform=iOS Simulator' -quiet build 2>&1 | grep 'warning:' | sort -u | wc -l`
  `xcodebuild analyze -scheme S -destination 'generic/platform=iOS Simulator' -quiet 2>&1 | grep 'warning:' | sort -u | head -40`
- Sources: xcode-build skill.
