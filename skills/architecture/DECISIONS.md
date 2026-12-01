# Decisions, platforms and ADRs

## Where the constraints hide

| Constraint | Look in |
| --- | --- |
| Hosting model (serverless, container, VM) | `vercel.json`, `netlify.toml`, `fly.toml`, `Dockerfile`, `serverless.yml`, `wrangler.toml`, `render.yaml`, CI deploy steps |
| Stores and services already paid for | env examples, ORM schema, `docker-compose.yml`, README, dependency list |
| Team and operations | README, CODEOWNERS, commit authors, absence of alerting or runbooks |
| Scale and growth | README, analytics docs, row counts in seed or fixture files, existing load notes |
| Past decisions | `docs/adr/`, `docs/decisions/`, a `CONTEXT.md` or glossary, closed PR discussions |
| Budget | README, billing docs, plan tiers in config |

Version-sensitive facts (limits, prices, supported runtimes, free-tier terms) come from the vendor's current docs or the registry, never from memory. Mark anything unverified.

## Platform choice from the workload

Describe one unit of work first: a request with its dependency calls, a job with its deadline, an artifact with its update path. Then find the disqualifiers, because preference comes second.

| Option | Reject it when |
| --- | --- |
| Static hosting plus CDN | The app needs server execution, private asset authorization or cache invalidation you cannot do |
| Serverless functions | There is no always-on process (so no in-process worker, no local files that persist, no long-lived connections or sockets), work must outlive the response, run time exceeds the function limit, or the database cannot take many short connections |
| Managed container service | Needs local state, special networking or a protocol the platform cannot expose |
| Single VM | Nobody owns patching, backups, restart and host loss recovery |
| Orchestrated cluster (Kubernetes) | No concrete need for scheduling or isolation across many workloads, and no one to run the control plane |

Two consequences to check every time: serverless plus SQLite file means writes do not persist or are per instance; serverless plus a library that expects a long-running worker (BullMQ, cron inside the app) means the worker never runs. In both cases the existing managed Postgres, a scheduled function or a database-backed queue is usually the answer.

Do not pick Kubernetes, multi-region, a service mesh or a second datastore by default. Equally, do not force serverless onto a process with long jobs, sockets or large local state. A single point of failure is acceptable when the stated availability target allows its recovery time, and that target is the number to quote.

## Comparing options

Compare against the constraints that decide, not a feature list. A table helps once there are more than two options or constraints; mark a hard blocker as a blocker, not a low score. Include a row for operating cost: who runs it, who is paged, what it costs idle.

Before recommending, try to refute it: write the one-sentence claim ("a single aggregate query meets p95 300 ms up to 5M orders") and ask what evidence would make it false. For choices that are costly to reverse, hand the claim and the constraints (not your reasoning) to a fresh reviewer, such as a subagent or a teammate, and ask for the strongest argument against. Weigh what comes back by whether it cites a constraint of this project.

Use the project's own words for domain terms. If the repo has a glossary or `CONTEXT.md`, reuse its terms and flag a conflict ("you call this a booking here and a reservation there") before it hardens into module names.

## ADR bar and template

Write an ADR when all three hold: undoing it means a migration or rewrite, a newcomer would be surprised, and there was a real alternative. Typical qualifiers: primary database, hosting platform, auth provider, service boundary, public API style, event or queue backbone. Typical non-qualifiers: a utility library, a formatter, an internal module layout. Match the repo's ADR location, numbering and headings if it has them, and raise a conflict instead of adding a second scheme. An ADR is short; it states the decision and why, not a tutorial. A changed decision gets a new ADR that supersedes the old one, and the old status changes; it is not edited in place.

```markdown
# NNNN. <decision in a few words>

Date: <YYYY-MM-DD>. Status: accepted.

## Context
<the problem and the constraints, with numbers>

## Options
| Option | <constraint 1> | <constraint 2> | <constraint 3> |
| --- | --- | --- | --- |

## Decision
<the choice and the deciding constraint>

## Consequences
<what gets easier, what gets harder, what to watch>

## Revisit when
<the measurable change that would reopen this>
```
