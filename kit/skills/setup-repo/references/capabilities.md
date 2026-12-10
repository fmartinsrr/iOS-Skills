# Capabilities

## Evidence (run from the repo root; skip what doesn't apply)

- Targets and extensions:
  `grep -ho 'productType = "[^"]*"' */project.pbxproj | sort | uniq -c`
- Platforms, devices, Mac and visionOS modes:
  `grep -hoE '(SDKROOT|TARGETED_DEVICE_FAMILY|SUPPORTS_MACCATALYST|SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD|SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD|[A-Z]+_DEPLOYMENT_TARGET) = [^;]+' */project.pbxproj | sort -u`
- Orientation and forced appearance:
  `find . -name Info.plist -not -path './Pods/*' -not -path './.build/*' -print0 | xargs -0 grep -hoE 'UISupportedInterfaceOrientations|UIUserInterfaceStyle' ; grep -hoE 'INFOPLIST_KEY_(UISupportedInterfaceOrientations[^;]*|UIUserInterfaceStyle[^;]*)' */project.pbxproj | sort -u`
- Frameworks in use:
  `grep -rhoE '^(@[a-zA-Z]+ )?import [A-Za-z]+' --include='*.swift' --exclude-dir=Pods --exclude-dir=.build . | awk '{print $NF}' | sort | uniq -c | sort -rn`
- Languages: `knownRegions` in project.pbxproj, and
  `find . -name '*.xcstrings' -not -path './.build/*' -print0 | xargs -0 jq -r '.sourceLanguage, (.strings[].localizations // {} | keys[])' | sort | uniq -c`
- Accessibility work so far (count of accessibility modifiers, then fixed font sizes):
  `grep -rhoE 'accessibility(Label|Hint|Value|Element|AddTraits|Action)' --include='*.swift' . | wc -l`
  `grep -rho '\.font(\.system(size:' --include='*.swift' . | wc -l`
- Permissions and services: `NS…UsageDescription` keys in Info.plist or `INFOPLIST_KEY_NS…` in project.pbxproj; keys in `*.entitlements`.
- C, C++, Objective-C code:
  `find . \( -name '*.c' -o -name '*.cpp' -o -name '*.m' -o -name '*.mm' \) -not -path './Pods/*' -not -path './.build/*' | wc -l`

`TARGETED_DEVICE_FAMILY`: 1 iPhone, 2 iPad, 3 Apple TV, 4 Apple Watch, 6 Mac Catalyst, 7 Apple Vision.

## What to ask

Evidence shows what the app does today, not what it must do. Always confirm:

- Minimum OS and devices, including planned ones (iPad, Mac, visionOS, Watch).
- Accessibility level: VoiceOver and Dynamic Type required, best effort, or not yet.
- Languages now and planned; right-to-left.
- Appearance: light and dark, or one forced.
- Integrations planned soon: widgets, App Intents, Siri, Apple Intelligence, notifications, Live Activities.
- Xcode MCP for builds, previews, and device checks: wanted or not.

## AGENTS.md section (at most 7 lines)

```markdown
## Capabilities
- Platforms: <devices and minimum OS; what is not supported>
- Orientation: <per device>
- Accessibility: <required level>
- Languages: <source + others; RTL yes/no>
- Appearance: <light and dark / forced>
- Integrations: <widgets, intents, notifications, …>
```

## Capability → Xcode skill group

| Capability | Group |
|---|---|
| SwiftUI | `swiftui` |
| iPad | `ipad` |
| Native macOS target | `macos` |
| App Intents, Shortcuts, Spotlight, configurable widgets | `intents` |
| Siri integration | `siri` |
| Apple Intelligence, Foundation Models | `ai` |
| VoiceOver, Dynamic Type, or contrast required | `a11y` |
| More than one language, now or planned | `l10n` |
| Document-based app | `documents` |
| C, C++, or Objective-C code, or a security-settings audit | `security` |
| Xcode MCP wanted | `xcode-mcp` |

Groups not in the table (`default`) always stay installed. Run `"<install>" --list` to see which skills each group holds in this Xcode.
