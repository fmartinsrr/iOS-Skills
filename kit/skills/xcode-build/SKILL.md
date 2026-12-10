---
name: xcode-build
description: Build, test, and read failures for Xcode projects and Swift packages from the command line with minimal output. Use before running xcodebuild, swift build/test, simctl, or xcresulttool.
---

# Build and test with low output

xcodebuild logs are huge. Never print a full log into the conversation: use `-quiet`, `tail`, `grep`, or a result bundle.

## Order of preference
1. Xcode MCP tools (`BuildProject`, test tools) when the `xcode` MCP server is connected and the project is open in Xcode.
2. Commands in CLAUDE.md.
3. The recipes below.

## Discover
- Schemes: `xcodebuild -list -json`. If a `.xcworkspace` exists, pass `-workspace X.xcworkspace`; it wins over the `.xcodeproj`.
- Simulators: `xcrun simctl list devices available | grep -E 'iPhone|iPad|Watch|Vision'`. Use an existing one; don't create or erase simulators.
- Settings: `xcodebuild -scheme S -showBuildSettings 2>/dev/null | grep -E 'DEPLOYMENT_TARGET|SWIFT_VERSION|SDKROOT|DEFAULT_ACTOR_ISOLATION'`

## Compile check (no simulator needed)
```sh
xcodebuild -scheme S -destination 'generic/platform=iOS Simulator' -quiet build 2>&1 | tail -40
```
Other destinations: `generic/platform=watchOS Simulator`, `generic/platform=visionOS Simulator`, `platform=macOS`.

## Tests
```sh
R="$TMPDIR/S-$(date +%s).xcresult"
xcodebuild test -scheme S -destination 'platform=iOS Simulator,name=<existing sim>' \
  -resultBundlePath "$R" -quiet 2>&1 | tail -30
xcrun xcresulttool get test-results summary --path "$R" --compact
```
- One test: `-only-testing:Target/Suite/testName` (XCTest) or `-only-testing:Target/Suite/testName()` (Swift Testing).
- Failure details: `xcrun xcresulttool get test-results tests --path "$R" --compact`, then filter for failed tests.

## Swift packages
- `swift build 2>&1 | grep -E 'error|warning' | head -30`, `swift test --filter Suite/testName`.
- If the package is iOS-only, `swift build` (macOS) fails; use `xcodebuild -scheme <Package> -destination 'generic/platform=iOS Simulator' build`.

## Common failures
- "Macro … must be enabled" or plugin validation errors: add `-skipMacroValidation -skipPackagePluginValidation` (trusted repos only).
- "database is locked" or stalls while Xcode is building the same project: add `-derivedDataPath .build/xcode` (slower first build).
- Don't run `clean` or delete DerivedData unless the error is clearly stale state (missing module after a branch switch).
- Never build for a physical device or touch signing settings unless asked.
