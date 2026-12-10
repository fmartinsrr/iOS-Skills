# Native checklist

The Capabilities section in AGENTS.md settles many items: required ones are mandatory, unsupported ones are N/A. Decide the rest for this feature, or mark them N/A with a reason.

## States
- Loading, empty, error with retry, stale or partial data, offline
- First launch, signed out, no permission granted

## Layout
- Smallest supported iPhone through largest; landscape
- iPad: size classes, split view, Stage Manager, pointer and keyboard
- Other targets in this app: Mac, visionOS, watchOS, widgets
- Safe areas, keyboard avoidance, scrolling with long content

## Accessibility
- Dynamic Type up to the largest accessibility size without clipping
- VoiceOver labels, traits, and reading order; custom actions where gestures are used
- Reduce Motion, Increase Contrast, color not the only signal, 44 pt hit targets

## Appearance
- Dark mode, accent and tint, high contrast

## Localization
- Every string in the String Catalog, with plurals and translator comments
- Right-to-left layout, long translations, locale formatting for dates, numbers, and currency

## Data and lifecycle
- Persistence and migration of existing data
- Background, foreground, termination; state restoration
- Entry points: deep link, notification, widget, App Intent, Spotlight
- Concurrency: what runs on the main actor; cancellation when the view goes away

## Permissions and privacy
- Permission prompt timing and the denied state
- Privacy manifest and data-use declarations; secrets in the Keychain

## Integrations (only if relevant)
- Haptics, share sheet, App Intents, widgets, notifications, Handoff

## Performance
- Long lists stay lazy; image loading and caching; launch-time impact

## Release
- Feature flag, analytics events, minimum OS gating with availability checks
