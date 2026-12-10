# Code slop

Generated code tends to add things nobody asked for. Check the diff for each item; the project's documented style wins over this list.

## Comments
- Comments that restate the next line, narrate the change ("Added to fix…", "Updated to use…"), or talk to the reader. Keep comments that explain why.
- Doc comments on private or obvious members. Public API gets doc comments that say what callers need.
- `// MARK:` on every few lines, emoji, banners.

## Defensive code with no threat
- Nil checks, `guard`s, and fallbacks for values the types or callers already guarantee.
- `catch { print(error) }` or `try?` that hides a failure the caller needs. Handle it, propagate it, or state why it's safe to ignore.
- Default values that mask bugs (`?? ""`, `?? 0`) where an absent value is an error.

## Speculative generality
- A protocol with one conformer and no test fake, factories, builders, managers, or generic parameters the code doesn't need yet.
- Configuration flags and parameters with a single value in use.
- Wrappers that only forward calls.
- Types named `…Manager`, `…Helper`, `…Utils`, `…Handler` that collect unrelated jobs.

## Noise
- Leftover `print` debugging, commented-out code, `TODO: implement` placeholders, unused imports, parameters, and properties.
- Annotations the project doesn't use: redundant `@MainActor` under default main-actor isolation, `public` on internal types, explicit types the compiler infers when the codebase omits them.
- Duplicated literals and magic strings that already have a constant or enum in the codebase.

## Tests
- Tests that recompute the expected value the way the code does, assert on mocks instead of behavior, or snapshot everything.
