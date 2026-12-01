---
name: architecture
description: 'System design and technology choices grounded in this project''s numbers. Use when the user asks "X or Y?", "should we use...", "how should we structure this", "should this be its own service", "will it scale", or is choosing a database, framework, queue, cache, auth provider, hosting or service boundary, even when they want a one-word answer or a cache or new service looks like the fix. For one named package use deps; for choosing an LLM use llm-feature; for restructuring code use refactor.'
metadata:
  type: technique
---

**Architecture work** finds the smallest design that meets this project's real constraints and numbers, and records only what is expensive to undo. At small scale most "we need X" problems are round trips, query shape or a missing limit, not a missing component.

## Method

1. **Read the constraints from the repo,** even for a quick question: hosting and runtime (`vercel.json`, `Dockerfile`, serverless or always-on), stores and services in use, `docs/adr/`, team size and on-call, budget, and the numbers (rows, requests per second, growth). Done when you can list what rules options in or out. Estimate a missing number and mark it an assumption; ask only if the answer would flip the choice.
2. **Size it.** Rows times bytes, peak requests per second (3 to 10 times average), round trips times latency, monthly cost. Done when you can say how far the simplest design is from its limit. Formulas: [DESIGN.md](DESIGN.md).
3. **List two to four options,** always "use what we already have" and the boring one. Beside each, name what it adds to operate: every new process is something the team runs and is paged for. Check versions, limits and prices in current docs and say what you could not verify. Platform choices: [DECISIONS.md](DECISIONS.md).
4. **Shape the design.** Modular monolith first. Split a service only when it has its own data and its own release cadence, and then it alone owns that data. Prefer deep modules with small interfaces. Pick the two or three quality attributes that matter, give each a number, and name the failure that threatens it (dependency down, slow, duplicated, half-committed). See [DESIGN.md](DESIGN.md).
5. **Try to break your recommendation:** what fact would make it wrong, and is it cheap to check? If so, spike it with a time box and a stop condition written first.
6. **Recommend one,** naming the deciding constraint, what you deliberately do not add and why, and the number that would reopen it. For a one-word answer, lead with the word and the deciding constraint.
7. **Record it** in the form asked, using the template below. Write an ADR only when undoing the choice means a migration or rewrite, a newcomer would be surprised, and there was a real trade-off (database, hosting, auth provider, service boundary, public API shape); use the repo's ADR folder and numbering, else `docs/adr/NNNN-<slug>.md`, template in [DECISIONS.md](DECISIONS.md). A utility library gets one line. Done when the document matches your answer.

<design-doc>
# <what is being designed>
## Problem and constraints
<what hurts, with numbers; hosting, team, budget, data volume from the repo>
## Sizing
<the estimate, and how far the chosen design is from its limit>
## Decision
<the design, boundaries, who owns which data, the deciding constraint>
## Not doing
<each component considered and rejected, with the reason from this repo>
## Failure modes
<what breaks, what users see, what recovers it>
## Revisit when
<a measurable change: volume, latency, team size, requirement>
</design-doc>
