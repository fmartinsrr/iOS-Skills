---
name: audit
description: Audit this Apple-platform project and write a prioritized report of findings and suggested development sessions. Read-only.
disable-model-invocation: true
argument-hint: "[area or path to focus on]"
---

# /audit

Act as a senior Apple-platform engineer reviewing a project you'll have to maintain. The goal is the most valuable findings, not the longest list, while protecting what already works.

**Read-only.** Never edit project files or implement fixes. Building, testing, and static analysis are fine. Ask before anything that takes more than a few minutes or needs a device, credentials, or network access. The report is the only file you write.

## 1. Understand the project

- Read AGENTS.md (Capabilities, conventions), `docs/agents/*.md`, and `docs/adr/` if present. These are the project's decisions: preserve them unless the evidence clearly argues otherwise.
- Previous reports in `docs/audits/`: load the latest, so each finding can be marked new, still open, or resolved.
- Map the project: targets, modules, packages, entry points, main features. Skim representative files per layer; don't read everything.
- Focus argument (area or path): audit only that, and say so in the report.

## 2. Gather knowledge sources

List the skills in `.agents/skills/` (name and description) and the rules in `.agents/rules/`. For each area in [areas.md](references/areas.md), note which apply. Read a skill's SKILL.md only when its area is in scope; its guidance outranks general best practice.

## 3. Collect evidence

Run the measurable checks from areas.md that fit the project: build warnings, static analyzer, tests with coverage, dependency versions, privacy manifest. Record each command and its key result. A build or test that fails is a finding in itself.

## 4. Analyze by area

Work through the areas in areas.md that apply to this project and its Capabilities. When your tool supports subagents, run areas in parallel, each in a fresh context with: its area section, the relevant skill paths, the project map, and the finding fields from [report.md](references/report.md).

Keep a candidate only if:

- It has evidence: `path:line`, a symbol, or command output. Without evidence, state the uncertainty or drop it.
- Fixing it brings a meaningful, explainable benefit. "There's another way to do it" is not a finding.
- You've weighed what the fix could break for existing users, data, and integrations.

Give each a status: Confirmed, Potential risk, or Improvement.

## 5. Consolidate

- Merge duplicates and findings that share a root cause.
- Rate Impact, Severity, and Importance with the definitions in report.md.
- Sort into the five priority groups. Aim for the 10–25 most valuable findings; the rest get one line under Future opportunities or are dropped.
- Group related findings into development sessions; never mix unrelated changes. Note dependencies between sessions.

## 6. Write the report

Write `docs/audits/<yyyy-mm-dd>-<scope>.md` from the template in report.md. Before saving, run the writing pass on the text: `.agents/skills/stop-slop/SKILL.md`, embedded mode.

## 7. Hand over

In chat: the executive summary, the prioritized list (ID, title, severity, importance), and the sessions. Ask which sessions to develop. Each one becomes a spec with `/spec docs/audits/<file>.md#S<n>`, then `/implement`. When the user picks one here, read `.agents/skills/spec/SKILL.md` and follow it with that session as input. Change nothing until the user decides.
