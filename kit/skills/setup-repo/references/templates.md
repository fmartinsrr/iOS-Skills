# Doc templates

Keep facts an agent can't get with one quick lookup: unwritten conventions, reasons, gotchas. Leave out generic advice, per-file listings, and anything the project files already state.

## AGENTS.md (at most 60 lines)

```markdown
# <App>

<One line: what it is.> Swift <version>, <default isolation / strict concurrency>. Xcode <major>.

## Capabilities
- <confirmed in the capabilities step; format in capabilities.md>

## Start here
- Design sketch or screenshot → `/design-to-screen` (`.agents/skills/design-to-screen/SKILL.md`)
- New idea → `/forge`, then `/spec`, then `/implement`
- Well-known feature (search, onboarding, settings…) → `/spec`, then `/implement`
- Bug, crash, or slowness → `/diagnose` (`.agents/skills/diagnose/SKILL.md`)
- Project health review → `/audit`; reports go in `docs/audits/`
- Agent setup check (conflicting or unneeded skills, MCP servers, hooks) → `/cleanup`
- Text or UI that reads as generated → `/stop-slop`
- How something works or flows (data, screens, launch) → `/explain` (`.agents/skills/explain/SKILL.md`)
- Specs live in `docs/specs/`.
- These commands run only when typed. When the user agrees to a suggested next step, read and follow `.agents/skills/<name>/SKILL.md` instead of invoking it.

## Commands
- Build: `<command>`
- Test: `<command>`
- One test: `<command>`
- Lint/format: `<command>`

## Read when relevant
- Before adding a feature or module: `docs/agents/architecture.md`
- Before building UI: `docs/agents/ui.md`
- Before writing tests: `docs/agents/testing.md`
- Before editing Swift: `.agents/rules/swift.md`
- App cycle (launch, screens, features, data): `docs/agents/app-map.md`
- Project terms: `docs/agents/glossary.md`

## Gotchas
- <non-obvious traps: generated code, required env, adding files to the project, secrets>
```

Include a "Read when relevant" line only for files that exist.

## CLAUDE.md

Exactly `@AGENTS.md`. Claude-only lines go below it, and only if truly needed.

## docs/agents/architecture.md (at most 80 lines)
- Modules, targets, and packages: what each owns and who may import whom.
- Data flow: state, navigation, DI, networking, persistence, each with one example file path.
- Where a new feature goes: folders and the files a typical feature adds.

## docs/agents/ui.md (at most 80 lines)
- Voice and capitalization for UI text.
- Design tokens: the API to use (`Color.brand.primary`, `.font(.app.title)`, spacing constants), not raw values.
- Reusable components: path and when to use each.
- Screen pattern: view and state split, loading/empty/error views, navigation API.
- Previews: required states and sample-data helpers. Accessibility baseline.

## docs/agents/testing.md (at most 80 lines)
- Test targets and what each covers; framework; snapshot tests if any.
- Seams: where tests attach (view models, services, reducers) and how dependencies are faked.
- Fixtures and sample data; how to run one test.
