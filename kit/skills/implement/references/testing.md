# Tests worth keeping

## A good test
- Goes through the public interface and checks behavior a caller cares about.
- Reads like a spec line: `@Test func checkoutConfirmsWithValidCart()`.
- Survives refactors; breaks only when behavior changes.
- Expected values come from the spec or a worked example: a literal, never recomputed the way the code computes it.

```swift
@Test func checkoutConfirmsWithValidCart() async throws {
    let store = CheckoutModel(payments: FakePayments(result: .approved))
    store.add(.sample)
    await store.checkout()
    #expect(store.state == .confirmed)
}
```

## Red flags
- Asserting that an internal method was called, or with which arguments.
- Faking your own types instead of the boundary they sit on.
- Reading private state or the database directly instead of using the interface.
- Writing all tests first and all code after. Work one behavior at a time.

## Fake only at boundaries
Network, persistence, clock, randomness, file system, and system services (location, notifications, StoreKit, HealthKit).

- Inject them: initializer parameters or the project's DI. Follow `docs/agents/testing.md` if it exists.
- One protocol method per operation (`fetchProfile(id:)`, `saveOrder(_:)`) rather than one generic `request(_:)`, so each fake returns one shape.
- Keep fakes next to the other test doubles in the repo.

## Swift Testing
- `#expect` for checks, `#require` to stop early when a precondition fails.
- Parameterize with `@Test(arguments:)` instead of copy-pasted tests.
- Async code: `await` the result; use `confirmation` for callbacks or events. No sleeps.
- Mark `@MainActor` on tests that touch main-actor types.
