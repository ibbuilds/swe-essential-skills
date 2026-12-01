# SWE Essential Skills: working plan

Working document. Deleted when the collection ships. Revised 2026-12-01 after a course correction: the objective is the finished collection, not this plan.

## Design principles

1. **Amplify, don't restrict.** A skill brings expertise, methodology and judgment that make the result better: concrete rules with their reasons, numbers, failure modes and decision criteria. Rituals, mandatory steps and excuse tables stay only where a baseline run showed the failure they prevent.
2. **Outcome, not compliance.** A skill earns its place when the software it helps produce is measurably better: hidden tests pass, mutants die, there are no oversells, no IDOR and no injection, it runs faster, and the code is smaller or simpler. A skill can earn its place even when Claude is already competent, if the outcome improves.
3. **Complete practical coverage.** Every lifecycle area that matters professionally has an owner in this pack. Vendor and expert collections are mined for their strongest knowledge, which is rewritten in our own words with attribution. They are not left as required installs.
4. **Progressive disclosure.** `SKILL.md` holds the judgment and method that apply every time. Domain depth (Postgres, React, OWASP, OTel) lives in sibling reference files loaded only on the branch that needs it, so tokens are spent only where they pay.
5. **User control.** Skills fire on the user's intent and support the user's workflow. No skill demands a sequence, and none blocks the user.
6. **Sustainable performance and simplicity everywhere.** Every build skill prefers the smallest sufficient design, reuse before new code, no unneeded dependency or abstraction, and efficiency by construction (I/O round trips, query shape, payload size, memory).

## Collection (target)

| Area | Skill | Origin | Owns |
| --- | --- | --- | --- |
| Specify | `spec` | rework | Technical requirements through a design interview: decisions, terms, non-goals, checkable acceptance |
| Design | `architecture` | replaces `decide` | System design and technology choices: constraints, boundaries and data ownership, quality attributes, failure modes, capacity estimates, ADRs |
| Plan | `tickets` | rework | Decomposition into tracer-bullet slices |
| Foundations | `foundations` | new | Repository and project setup: one-command dev loop, tests, typecheck, lint, CI, config and secrets layout, agent instructions |
| Build | `testing` | replaces `tdd` | Test-first development, test design and strategy, property-based tests, flaky tests, test doubles |
| Build | `backend` | new | Services and APIs: contracts and errors, authorization, idempotency, timeouts, retries, jobs and queues, API evolution |
| Build | `database` | new | Schema, queries and indexes, transactions and concurrency, zero-downtime migrations, backfills, backup and restore |
| Build | `frontend` | new | UI engineering: states, accessibility (WCAG 2.2 AA), async state correctness, Core Web Vitals, browser verification |
| Build | `security` | new | Secure construction and threat modelling: trust boundaries, authn/authz, injection, SSRF, secrets, privacy, LLM/agent boundaries |
| Build | `llm-feature` | rework | LLM features: evals first, prompts as files, structured output, model choice, cost and latency, agent tool safety |
| Build | `deps` | rework | Dependency selection, upgrades and supply-chain checks |
| Improve | `diagnose` | rework | Root-cause debugging |
| Improve | `refactor` | rework | Behavior-preserving restructuring and tech-debt triage |
| Improve | `performance` | replaces `perf` | Measured optimization and efficiency, with per-layer depth (web, database, backend, memory) |
| Verify | `done` | rework | Evidence that matches the claim; detecting a lowered bar |
| Deliver | `ship` | rework | PRs, CI/CD, containers and infrastructure as code, releases, rollouts and rollback |
| Operate | `operations` | replaces `incident` | Observability (logs, metrics, traces, SLOs, alerts), incident response, postmortems |

Code review and simplification stay with Claude Code's built-in `/code-review`, `/security-review` and `/simplify`. These are native capabilities, not third-party packs. The `security` skill covers building securely, which the built-in diff review does not.

## Hooks

Only the SessionStart activation hint remains. It is about 70 tokens, it measurably helped mid-task skills fire, and it informs rather than blocks. The runtime-enforcement roadmap (blocking Stop hooks, diff scanners, registry hooks) is dropped from this project: enforcement belongs to the user's environment and CI, not to a skills collection. `done` keeps lowered-bar detection as expertise.

## EvalGate v2

- **Behavior cases.** Each skill has at least two shell-trial cases on realistic small repos. The primary grader is executable (`type: command`): hidden tests, adversarial inputs, concurrency races, mutants, or measurements. Each case is validated by hand against a naive and a sound reference solution before any model run: naive fails, sound passes.
- **Arms.** Run with and without the plugin in a clean home, with the user's `CLAUDE.md` not loaded, at 3 runs per arm. Record cost, tokens and time per run. Rerun deltas within one run to 5 runs.
- **Triggers.** Direct, reworded, near-miss and unrelated cases per skill, via `claude plugin eval --ablation none`.
- **Keep or cut.** Keep a skill when the with-plugin arm wins on outcome graders without a cost blow-up. When the baseline already passes, harden the case (it may be too easy) before deciding. A skill whose best case still ties is cut or merged.
- **Results.** Results go to `evals/RESULTS.md`, generated by `npm run eval:summary`. README numbers come only from there.

## Repository

- TypeScript tooling (Node ≥22.18, no build step, `node --test`, `tsc`), replacing Python.
- `tmp/` is ignored. It holds local session scratch and research downloads and has never been committed.
- Docs:
  - `README.md`: purpose, collection, lifecycle map, boundaries, install, results, limits, credits per skill.
  - `docs/EVALS.md`: methodology.
  - `docs/REFERENCES.md`: provenance and licenses.
  - `.claude/CLAUDE.md`: authoring rules.
