---
name: forge
description: Sharpen an idea, plan, or design into settled decisions by interviewing the user, before writing a spec.
disable-model-invocation: true
argument-hint: "<idea or plan>"
metadata:
  source: "Adapted from mattpocock/skills grilling (MIT, see LICENSE.md)"
---

# /forge

Interview the user until you share one understanding. Map it as a **design tree**: every decision branches into the decisions that hang off it.

Work in **rounds**. The **frontier** is every decision whose prerequisites are settled: the questions you can ask now without guessing at answers you haven't heard. Ask the whole frontier in one round, then wait.

```
❓ **Q1** - **<title>**: <question, with options when there are any>

➡️ <your recommended answer>

---

❓ **Q2** - …
```

Word each question so "yes" accepts your recommendation. A question that depends on another open question in the same round waits for a later round.

Facts are your job: look them up in the code, the project, Apple's docs (use a subagent when your tool has one). Decisions are the user's: put each one to them.

For app features, the tree usually covers: who uses it and when, entry points, screens and states, data and where it lives, offline and errors, permissions, platforms and size classes, accessibility, what's out of scope.

Done when the frontier is empty: every branch visited, every fact looked up, nothing silently assumed. Confirm the shared understanding, then offer to write the spec. On yes, read `.agents/skills/spec/SKILL.md` and follow it here, with this conversation as its input. Kit commands can't be invoked as tools; reading the file is how you continue.
