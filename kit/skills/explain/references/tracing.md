# Tracing recipes

Search source only: add `--exclude-dir=.build --exclude-dir=Pods --exclude-dir=DerivedData` to every `grep -r`. Read each hit in context before drawing an arrow.

- Find a symbol: `grep -rnw --include='*.swift' 'OrderStore' .`
- Find a string key or name: `grep -rn --include='*.swift' '"orders"' .`

## Storage: where data lives

- SwiftData: `@Model` types; reads through `@Query` and `modelContext.fetch`; writes through `insert`, `delete`, and property changes followed by `save()`.
- Core Data: entities in `*.xcdatamodeld`; `NSFetchRequest<Entity>`, `@FetchRequest`, `NSFetchedResultsController`; writes through `context.save()`.
- SQLite or GRDB: table names in SQL strings and in `databaseTableName`; GRDB `ValueObservation` for live updates.
- Realm: `Object` subclasses, `realm.objects(_:)`, `.observe`.
- Small values: `UserDefaults` keys and `@AppStorage("key")`; Keychain items by service and account; files under `FileManager` URLs.
- Network: endpoint paths in request builders or generated clients; follow the decoded type to where it's stored or published.

## Propagation: how data moves

- Observation: `@Observable` properties read inside a view's `body` update that view.
- Combine: `@Published` properties, then `sink`, `assign`, `onReceive`; subjects (`PassthroughSubject`, `CurrentValueSubject`).
- Concurrency: `AsyncStream`, `for await`, `.task`, `Task { }`, actors.
- Callbacks: delegates (`weak var delegate`), closures stored as properties, completion handlers.
- Notifications: `NotificationCenter` post and observe by name. A name assembled at runtime is unverified.
- Key-value observing: `observe(\.keyPath)`.

## Injection: who gets which object

- SwiftUI: `.environment(_:)` with `@Environment`, `.environmentObject(_:)` with `@EnvironmentObject`, initializer parameters.
- Containers: registration and resolution calls (`register`, `resolve`, `@Injected`, factory types). Resolution by string or generic type is unverified until both ends are found.
- Singletons: `static let shared` and every `.shared` use.

## Navigation: how people reach screens

- SwiftUI: `TabView`, `NavigationStack(path:)`, `NavigationLink(value:)` with `.navigationDestination(for:)`, `.sheet`, `.fullScreenCover`, `.popover`, router or path enums.
- UIKit: `pushViewController`, `present`, `instantiateViewController(withIdentifier:)`, storyboard segues (`grep -n 'segue' --include='*.storyboard' -r .`).
- Deep links: `.onOpenURL`, `scene(_:openURLContexts:)`, `scene(_:continue:)`, notification taps, widgets, App Intents.

## Launch: what runs first

- Entry: the `@main` type; `App.init`; `UIApplicationDelegateAdaptor`; `application(_:didFinishLaunchingWithOptions:)`; `SceneDelegate`.
- Then: the root view and its `.task` and `.onAppear`, `scenePhase` changes, background tasks (`BGTaskScheduler`), push registration.

## Availability: when a feature shows up

Auth state checks, subscription and StoreKit entitlement checks, feature flags and remote config keys, `#available` and `@available`, entitlements, build configurations (`#if DEBUG`), A/B test assignments.

## When reading code isn't enough

Mark the arrow unverified and say what would confirm it: a breakpoint at a `file:line`, a log line, running the app (see the xcode-build skill). Adding temporary logs changes code, so ask first.
