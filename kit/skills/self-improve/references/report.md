# Report format

## Ratings

Rate every finding on all three scales; they answer different questions.

**Impact**: what could implementing the recommendation do to existing users and functionality? This is the risk of the fix, not of leaving the problem.
- Critical: could cause major regressions, data loss, widespread disruption, or break essential functionality (a persistence migration, an auth rewrite).
- High: could significantly affect existing functionality, workflows, compatibility, or integrations.
- Medium: could affect specific features, workflows, or groups of users.
- Low: limited, minimal risk to existing functionality.
- None: no meaningful effect on existing users or functionality.

**Severity**: how serious is the problem, and how likely is it to reach users?
- Critical: confirmed or highly likely crash, data loss, security breach, or failure of essential functionality.
- High: significant issue, strongly likely to affect users or disrupt important functionality.
- Medium: affects users under specific conditions or in particular workflows.
- Low: minor, with limited user-facing consequences.
- Informational: a potential concern, not a significant problem today.

**Importance**: how much does addressing it matter for the product? Weigh user value, business impact, technical debt, and long-term health.
- Critical: address immediately; blocks releases or threatens essential functionality, user data, or security.
- High: prioritize for the next development cycle.
- Medium: worth planned development work.
- Low: optional; schedule when there's capacity.
- Informational: no action needed now.

**Status**
- Confirmed: seen in the code, a build or analyzer result, or reproduced.
- Potential risk: plausible but unverified. Say what would confirm it.
- Improvement: nothing is wrong today; the change brings a clear benefit.

## Priority groups

1. Critical fixes: threaten stability, security, data integrity, or essential functionality.
2. High-priority improvements: significant problems to address soon.
3. Medium-priority improvements: valuable, can be planned.
4. Low-priority improvements: optional refinements and technical debt.
5. Future opportunities: longer-term architecture or product ideas, one line each.

Place by Importance, then Severity. A fix with high Impact may need a preparatory session first (tests around the current behavior, a migration plan).

## Template

```markdown
# Audit: <App>, <yyyy-mm-dd>

Scope: <whole project | focus>. Commit: <short sha>. Xcode <version>.
Previous audit: <file or none>. <n> resolved, <n> still open, <n> new.

## Executive summary
- Health: <one or two sentences>
- Biggest problems: <IDs, one line each>
- Main opportunities: <IDs, one line each>
- Overall risk: <low | medium | high, and why>
- Recommended order: <session IDs in order, with the reason>

## Evidence collected
| Check | Result |
|---|---|
| Build warnings | <count, top kinds> or "not run: <reason>" |
| Static analyzer | … |
| Tests and coverage | <pass/fail, per-target coverage> |
| Dependencies | <count, outdated or pinned to branches> |

## Findings

### 1. Critical fixes

#### F1. <Title>
- Category: <Architecture | Code Quality | Apple Best Practices | Performance | Stability | Security | UX | Compatibility | Testing | Dependencies | Build>
- Status: <Confirmed | Potential risk | Improvement>
- Impact: <…> · Severity: <…> · Importance: <…>
- Description: <the problem or opportunity, and why it matters>
- Evidence: <`path/File.swift:42`, `TypeName.method()`, command output>
- Affected areas: <features, components, user workflows>
- Recommendation: <the concrete change>
- Potential risks: <regressions or side effects the change could cause>
- Dependencies: <other findings or components to handle first>
- Suggested tests: <tests that prove the fix and guard against regression>
- Uncertainty: <what couldn't be verified; omit if nothing>
- History: <new | still open since <date>>

### 2. High-priority improvements
### 3. Medium-priority improvements
### 4. Low-priority improvements
### 5. Future opportunities
- <one line each>

## Resolved since the previous audit
- <old ID and title, with the evidence that it's fixed>

## Suggested development sessions

### S1. <Title>
- Findings: F1, F4
- Problem: <what to solve>
- Expected outcome: <what is true when done>
- Approach: <proposed implementation>
- Affected components and files: <paths>
- Acceptance criteria:
  - [ ] <criterion>
- Testing: <tests to add or run>
- Dependencies and risks: <sessions to do first; regression risks>
- Next: `/spec docs/audits/<file>.md#S1`

## Not verified
- <areas skipped or checks not run, and why>
```
