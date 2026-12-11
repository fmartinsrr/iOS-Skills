---
name: explain
description: Explain how something in the app works or flows (data, screens, launch, views, features) with a diagram and file:line evidence. Read-only.
disable-model-invocation: true
argument-hint: "<question> | app | simpler | deeper <node> | save"
metadata:
  source: "Re-explain and shared-vocabulary ideas adapted from mattpocock/skills wait-what and teach (MIT, see LICENSE.md)"
---

# /explain

Answer how something in the app works: one diagram and a short walk-through, every step traced in the code. Read-only: never edit project code.

## 1. Load what's known

- `docs/agents/glossary.md`, `docs/agents/app-map.md`, `docs/agents/architecture.md`, and saved explanations in `docs/agents/explain/`.
- A saved explanation already answers the question: check that it's still true before reusing it (`git diff --stat <its commit> -- <its files>`, and the symbols at its `file:line` references still exist). Refresh what changed.

## 2. Pick the shape

Choose one from the question: data flow, screen flow, launch sequence, view tree, or feature map. Shapes and templates: [diagrams.md](references/diagrams.md). `app` builds the app map (step 7).

## 3. Trace

Follow the real code from the starting point (a table, model, endpoint, screen, or symbol) to the end, with the recipes in [tracing.md](references/tracing.md).

- Every node and every arrow needs a `file:line`.
- A hop the code can't prove (a notification name built at runtime, dependency injection resolved by string, a closure passed through several layers, a storyboard identifier, Objective-C runtime calls) is **unverified**. Draw it dashed and say what would confirm it: a breakpoint, a log line, running the app. Never guess.
- Stop at the boundary the question asks about. Note side branches in one line instead of tracing them.

## 4. Answer

1. The answer in one or two sentences.
2. One diagram, at most 12 nodes. Collapse the rest into "…" and offer `deeper <node>`. Draw it as text in the chat; if your tool renders diagrams, also render the Mermaid version.
3. A walk-through numbered to match the diagram: one line per step, with `file:line`.
4. Not verified: each dashed arrow and why.

## 5. Terms

- Name things the way the user sees them and the way the code names them: "Orders" (`OrdersView`). Use exact type and member names.
- Never apply a pattern label the code doesn't use (Repository, Coordinator, MVVM, "service layer").
- Use the terms in `docs/agents/glossary.md`. Define a new domain term in a few words the first time it appears. Qualify ambiguous words: "session" could be the sign-in session or `URLSession`.
- After answering, offer to add the terms you defined to `docs/agents/glossary.md`. Create it on first use: one line per term with its meaning and code name.

## 6. Follow-ups

- `simpler`: re-explain the last answer with more context and plainer words. Short sentences, one idea each, glossary terms only, no new jargon.
- `deeper <node>`: zoom into one node with its own diagram.
- `save`: write the answer to `docs/agents/explain/<topic>.md` with the Mermaid diagram, the walk-through, the date, and the commit (`git rev-parse --short HEAD`). Run the writing pass first (`.agents/skills/stop-slop/SKILL.md`, embedded mode).

## 7. App map (`/explain app`)

Build `docs/agents/app-map.md`, at most 120 lines, from the app map template in diagrams.md:

- **Launch**: from app start to the first screen, for each starting state (first launch, signed out, signed in).
- **Screens**: the main screens by title and how people reach them.
- **Features**: what people can do and when it's available (signed in, subscription, feature flag, OS version).
- **Data**: the main stores and models, and which screens read and write them.

Show the draft and confirm before writing. Stamp it with the date and commit. Other skills read it when it exists; re-run `/explain app` after big changes.
