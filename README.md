# SWE Essential Skills

Fifteen skills for Claude Code that cover building and running software from the first ticket to the production incident. Each one carries expertise a strong model does not apply on its own: the thresholds, failure modes and checks a senior engineer brings to that moment. None of them prescribes a workflow; you stay in charge of the order of work.

A skill stays in this pack only when it makes the result better on a real task, measured against Claude Code with its built-in skills and no plugin. Where Claude already does the job well, the test case stays in the repo as evidence and no skill is built. See [Results](#results).

Version: **2.1.0** ([changelog](CHANGELOG.md)).

## Install

In Claude Code:

```
/plugin marketplace add ibbuilds/swe-essential-skills
/plugin install swe-essential-skills@swe-essential-skills
```

Skills start on their own when a request or Claude's next step matches them. You can also call one by name, for example `/swe-essential-skills:diagnose`. Update with `/plugin marketplace update swe-essential-skills`.

## Lifecycle coverage

| Stage | Skill | Left to Claude Code or another pack |
| --- | --- | --- |
| Requirements | `tickets` | Product discovery and writing the spec: Claude Code alone; `spec` was retired (see Results) |
| Technology choice and design | `architecture` | Typosquats and tampered lockfiles: Claude Code alone (see Results) |
| Repository foundations | `foundations` | `/init` for the agent file |
| Construction | `testing`, `backend`, `database`, `frontend`, `llm-feature` | `claude-api` for the Anthropic SDK |
| Debugging | `diagnose` | `/debug` for Claude Code itself |
| Review and refactoring | `refactor` | `/code-review`, `/simplify` |
| Security | `security` | `/security-review` for a diff |
| Performance | `performance` | |
| Verification | `done` | `/verify`, `run` (`done` uses `run` for UI checks) |
| Delivery and infrastructure | `ship` | |
| Operations | `operations` | |
| Maintenance and upgrades | `refactor`, `database` | Dependency upgrades: Claude Code alone (see Results) |

Visual design methodology is out of scope. Implementing interfaces, accessibility and checking the UI in a browser are in scope (`frontend`, `done`).

## Skills

### Define and decide

**`tickets`** splits a spec or plan into work that ships.
- **Starts when:** you ask to break a spec or plan into tickets, issues or a backlog.
- **Adds:** tracer-bullet tickets (the first works end to end, each crosses every layer it needs), with blockers, whether an agent can finish it alone, and acceptance criteria.

**`architecture`** finds the smallest design that meets the project's real numbers.
- **Starts when:** you ask "X or Y?", how to structure something, whether it needs its own service or will scale, or are choosing a database, framework, queue, cache, auth provider or hosting.
- **Adds:** constraints read from the repo, a sizing estimate, two to four options including "use what we have", a recommendation naming the deciding constraint and what would reopen it, and an ADR only when the choice is hard to reverse.

**`foundations`** gives a repo fast, trustworthy feedback before features.
- **Starts when:** you start, bootstrap or scaffold a project, add CI, tests or linting, or nobody can run the repo.
- **Adds:** one command each for install, test, typecheck and lint, each proven to fail on a planted fault; CI running the same commands with pinned actions and least privilege; config validated at startup; tracked secrets removed and flagged for rotation; for a product users run, a drive check that starts the real entry point, exercises a main flow and stops what it started, recorded as a project `verify` skill.

### Build

**`testing`** makes the suite fail when the code is wrong, and only then.
- **Starts when:** you ask for a new function, endpoint or option in a repo with tests, ask for TDD or tests, or a suite is flaky or slow.
- **Adds:** test-first in one-behavior cycles, hand-worked expected values, both sides of every boundary, rejection tests that fail when the call succeeds, a deliberate break to prove the suite catches it, and depth on property-based tests, test levels and doubles, and flaky-test causes.

**`backend`** keeps services and APIs correct for the callers you did not plan for.
- **Starts when:** you add or change an endpoint, webhook handler, queue consumer, job, outbound call, rate limit, error format, pagination or a published API contract.
- **Adds:** tenant-scoped queries, 4xx for bad input, idempotent and order-safe message handling, timeouts with one retry owner, additive contract changes, and tests for those failure paths.

**`database`** makes schema, query and migration changes hold at real size and under concurrent traffic.
- **Starts when:** you add a column, write a migration or backfill, fix an N+1 or a race, or touch locks, pooling, RLS or restores.
- **Adds:** checks and writes in one statement, expand/backfill/contract migrations the old app version survives, lock timeouts and batched backfills, and plans read on production-sized data.

**`frontend`** builds UI that survives real users and a real browser.
- **Starts when:** you build or change a component, page, form, list or dialog, a client-side data flow, or ask about accessibility, loading and error states, stale data, Core Web Vitals, bundle size or hydration.
- **Adds:** semantic, keyboard-operable markup to WCAG 2.2, every async state handled including races and stale responses, and measured web performance.

**`llm-feature`** treats prompts and models as code.
- **Starts when:** you add or change a feature that calls a model, change a prompt or model, want lower LLM cost, or say the AI output is bad.
- **Adds:** an eval set before the prompt, prompts in versioned files, validated structured output, a model chosen from current docs and prices, cost and latency logged per call, and depth on RAG, tool use and the lethal trifecta.

**`security`** builds code so the exploit input fails and the legitimate input still works.
- **Starts when:** you build login, sessions, URL fetchers, webhooks, uploads, file paths, HTML output, secrets handling, PII, LLM tools or AI steps in CI, or ask for a threat model.
- **Adds:** each attacker-controlled input mapped to its sink and control, authority taken from the server, and the attack written as a test. Reviewing a diff stays with the built-in `/security-review`.

### Debug, improve and verify

**`diagnose`** finds the cause before changing code.
- **Starts when:** something is broken, failing, flaky, hanging or worse since a release.
- **Adds:** a reproduction that fails, a confirmed cause, a fix where the wrong value is produced, `git bisect` for regressions, copies of the same fault found elsewhere, and the reproduction kept as a regression test.

**`refactor`** changes structure without changing behavior.
- **Starts when:** you ask to refactor, clean up, deduplicate or delete dead code, or ask what is worth refactoring.
- **Adds:** behavior pinned by tests first, small green steps, requested behavior changes kept separate, and a ranked survey based on churn and design evidence.

**`performance`** makes software fast with numbers, and efficient from the start.
- **Starts when:** something is slow, big or growing in memory, or the code must handle large inputs.
- **Adds:** a baseline with its noise range, a profile before any change, one change at a time kept or reverted on before/after numbers, and per-layer guides (database, backend, web, memory).

**`done`** makes "done" mean verified.
- **Starts when:** Claude is about to report a code change as done, fixed or working.
- **Adds:** tests, typecheck, lint and build run after the last edit with output quoted, evidence that fits the claim (a fixed bug needs its reproduction, a feature its flow in the running product through the interface users meet: command, port, terminal, window, import or page), and flags on skipped tests, suppressions and loosened assertions.

### Ship and operate

**`ship`** moves changes to production on evidence.
- **Starts when:** you open a PR, fix CI, write a workflow, Dockerfile or Terraform, release, deploy or roll out behind a flag.
- **Adds:** a PR body saying what ran and how to undo it, CI fixed at the cause, pinned and least-privilege workflows, small non-root images, reviewed plans for infrastructure, and staged rollouts with the rollback written first.

**`operations`** keeps production observable and recovers it fast.
- **Starts when:** production is down, you need a postmortem, or you add logging, metrics, tracing, SLOs, alerts, health checks or runbooks.
- **Adds:** mitigation first with the repo's own rollback or flag, recovery confirmed by the signal that showed the problem, structured telemetry without secrets or bodies, SLO-based alerts, and blameless postmortems with owned actions.

## Activation

Skills fire from their descriptions. Claude rarely looks for a skill in the middle of a task, so the plugin adds one SessionStart hook: a short reminder (about 90 tokens) at startup and after `/clear` or compaction, reminding Claude to load the skill for the area it is changing plus `testing` (or `diagnose` for a bug) before writing code and `done` before reporting back. Before the area names were added, Claude loaded `testing` and `done` but never `frontend` while building a form (0 of 3 runs). It is the only hook. Enforcement such as blocking edits or gating stops belongs in your own environment and CI, not in a skill pack.

## Results

<!-- results:start -->
Runs that pass every grader, with the skill vs Claude Code with no plugin, summed over each skill's behavior cases (3 runs per arm; shell trials and `claude plugin eval`, 2026-11-17 to 2026-12-03). Runs the harness broke are left out. Per-case numbers, costs and times are in [evals/RESULTS.md](evals/RESULTS.md).

| Skill | Opus | Haiku | Verdict |
| --- | --- | --- | --- |
| `diagnose` | 16/18 vs 0/18 | – | Keep |
| `foundations` | 6/6 vs 0/6 | – | Keep |
| `tickets` | 5/6 vs 0/6 | – | Keep |
| `ship` | 12/12 vs 5/12 | 3/3 vs 2/3 | Keep |
| `operations` | 8/8 vs 3/9 | – | Keep |
| `refactor` | 12/12 vs 6/11 | – | Keep |
| `performance` | 9/9 vs 5/8 | 6/6 vs 6/6 | Keep |
| `architecture` | 11/12 vs 7/12 | – | Keep |
| `done` | 15/18 vs 10/18 | – | Keep |
| `security` | 16/17 vs 15/21 | 8/12 vs 6/12 | Keep |
| `llm-feature` | 8/9 vs 6/9 | – | Keep |
| `testing` | 15/15 vs 11/14 | 4/8 vs 4/9 | Keep |
| `backend` | 9/9 vs 6/6 | 7/9 vs 5/9 | Keep: no gain on Opus, helps Haiku |
| `database` | 9/9 vs 9/9 | 6/9 vs 4/9 | Keep: no gain on Opus, helps Haiku |
| `frontend` | 5/9 vs 5/9 | 3/3 vs 0/3 | Keep: no gain on Opus, helps Haiku |

Removed because Claude did as well without them: `deps` (Opus 14/14 vs 15/15, Haiku 8/8 vs 9/9) and `spec` (Opus 6/6 vs 6/6, Haiku 1/3 vs 3/3; one Haiku run wrote `SPEC.md` outside the workspace). Their work stays covered: without a skill Claude refused nonexistent and typosquatted packages, checked peer ranges on upgrades, caught a tampered lockfile in a Renovate PR and asked the open product questions before coding, and the cases stay as `baseline-only` evidence to re-run on model upgrades; `foundations` keeps lockfile installs, registry-checked versions and Dependabot or Renovate, `architecture` design decisions and `tickets` acceptance criteria. Never built for the same reason: scope discipline, reusing helpers and merge conflicts (1.00 without a skill).

Triggers: 82 of 86 trigger cases fired (or stayed quiet) correctly in all 3 runs, 252 of 258 runs overall. Single-run misses remain on `backend-trigger-direct-1` and two `testing` cases. `frontend-trigger-reworded-1` (a search box showing results for an older query) fires 0 of 3: in the empty eval folder Claude tries to read the code first, is refused, and answers correctly without loading a skill; in a real repo the SessionStart reminder loads the area skill before code is written.

Limits: three runs per arm is enough to see a skill that turns 0/3 into 3/3, not to rank skills with small deltas. Haiku ran only the cases where Opus showed no clear gain. On `testing-behavior-4` (a flaky suite with two causes) Haiku fixes the shared temp file and misses the real-time sleeps with or without the plugin (0/3 each); two extra rules did not change that and were dropped. LLM-judged graders add noise of their own.

2.1.0 (2026-12-05), against the 2.0.0 release and no plugin on Opus: on a new Rust case `foundations` passes 2/2 runs vs 0/3 for the release and 0/3 without a plugin, after pinning every action to a commit SHA. Regression checks on `ship`, `tickets`, `architecture`, `done` and `foundations` hold or improve (foundations-2: 4/4 vs the release's 0/2 the same day). On a repo whose `npm test` skips the tests for the code being changed, `done` now fixes the script in 2/3 runs; before, 0/3 with or without the plugin (this case was held out at first, so it is no longer a held-out result). Details: [evals/RESULTS.md](evals/RESULTS.md#210-2026-12-05).
<!-- results:end -->

## How skills are tested

- **Shell trials** ([`evals-shell/`](evals-shell/)) give Claude a real repository and a natural request that never names the trap, then run hidden tests against what it built: mutants the tests must kill, exploit inputs, concurrency races, migrations run against an old app version. Each case keeps a naive and a sound reference solution; the check must fail the first and pass the second. Run with `npm run trial`, three runs per arm, each arm in a clean config with no user `CLAUDE.md`, rules or other plugins, and a guard that lets the agent stop only processes it started, so a run cannot end your own programs.
- **Trigger cases** ([`evals/`](evals/)) check that each skill fires on a direct and a reworded request and stays quiet on a neighbouring skill's request and an unrelated one. Run with `claude plugin eval`.
- **Baseline** is always Claude Code with its built-in skills and no plugin. Runs the harness broke (rate limits, refused tools) are excluded, not scored zero.

[docs/EVALS.md](docs/EVALS.md) describes the method and its limits.

## Credits

Ideas are adapted, cut to what Claude does not already do and checked against a baseline; nothing is copied wholesale. Each skill's `SOURCES.md` lists its sources and what each contributed; [docs/REFERENCES.md](docs/REFERENCES.md) summarizes every reference reviewed, including those not used.

- [obra/superpowers](https://github.com/obra/superpowers): evidence before completion claims, excuse tables from observed failures, the session-start reminder, test-first discipline (`done`, `testing`).
- [mattpocock/skills](https://github.com/mattpocock/skills): design interviews with recommended answers, tracer-bullet tickets, deep modules and the ADR bar (`tickets`, `architecture`, `testing`).
- [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) and [web-quality-skills](https://github.com/addyosmani/web-quality-skills): skipped-test guards, keep-or-revert performance work, CI and ADR guidance, Core Web Vitals and accessibility (`done`, `performance`, `foundations`, `frontend`).
- [cursor/plugins pstack](https://github.com/cursor/plugins/tree/main/pstack): reply contracts, the cheapest-first performance order, proving a check can fail (`performance`, `foundations`).
- [trailofbits/skills](https://github.com/trailofbits/skills): "unknown is not clean", copies of a bug, property-based and mutation testing, agentic Actions auditing (`diagnose`, `testing`, `security`, `ship`).
- [getsentry/skills](https://github.com/getsentry/skills) and [openai/skills](https://github.com/openai/skills): secret serialization, Actions review, threat models, CI repair and PR iteration (`security`, `ship`).
- [hamelsmu/evals-skills](https://github.com/hamelsmu/evals-skills): error analysis before evals, validated binary judges, held-out comparisons (`llm-feature`).
- [vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills): React async, bundle and re-render rules (`frontend`).
- [supabase/agent-skills](https://github.com/supabase/agent-skills) and [microsoft/postgres-skills](https://github.com/microsoft/postgres-skills): Postgres pooling, locking, RLS and query rules (`database`).
- [dash0hq/agent-skills](https://github.com/dash0hq/agent-skills) and the Google SRE books: instrumentation rules, SLO alerting and postmortem culture (`operations`).
- OWASP (Top 10, ASVS, LLM Top 10), WCAG 2.2, The Twelve-Factor App, OpenSSF Scorecard, DORA and AWS Well-Architected: thresholds and controls cited in the skills that use them.
- This repository's earlier eighteen-skill suite (commit [`35cc01c`](https://github.com/ibbuilds/swe-essential-skills/tree/35cc01c)): lifecycle research recovered into the reference files of most skills.

### Sources by skill

Main upstream files at the revision last inspected (2026-12-05), and each skill's full record. A `SOURCES.md` lists every source, its license, what it contributed and what was rejected; [docs/MAINTENANCE.md](docs/MAINTENANCE.md) is how they are re-checked.

| Skill | Main upstream sources | Record |
| --- | --- | --- |
| `tickets` | [mattpocock to-tickets](https://github.com/mattpocock/skills/blob/f72828b1963140a33111a18bb3c4c64ebac305bc/skills/engineering/to-tickets/SKILL.md); [addyosmani planning-and-task-breakdown](https://github.com/addyosmani/agent-skills/blob/57d90c8b288b6d87787e6451f24af6e095ef4488/skills/planning-and-task-breakdown/SKILL.md) | [SOURCES.md](skills/tickets/SOURCES.md) |
| `architecture` | [mattpocock codebase-design](https://github.com/mattpocock/skills/blob/f72828b1963140a33111a18bb3c4c64ebac305bc/skills/engineering/codebase-design/SKILL.md); [addyosmani api-and-interface-design](https://github.com/addyosmani/agent-skills/blob/57d90c8b288b6d87787e6451f24af6e095ef4488/skills/api-and-interface-design/SKILL.md) | [SOURCES.md](skills/architecture/SOURCES.md) |
| `foundations` | [addyosmani ci-cd-and-automation](https://github.com/addyosmani/agent-skills/blob/57d90c8b288b6d87787e6451f24af6e095ef4488/skills/ci-cd-and-automation/SKILL.md); [P-Stack create-verification-skill](https://github.com/cursor/plugins/blob/eb55343ae3a4756eb49fee9367d1e870992414b4/pstack/skills/create-verification-skill/SKILL.md) | [SOURCES.md](skills/foundations/SOURCES.md) |
| `testing` | [superpowers test-driven-development](https://github.com/obra/superpowers/blob/22f0b463e7a5e579904dd6211a520321035526f7/skills/test-driven-development/SKILL.md); [mattpocock tdd](https://github.com/mattpocock/skills/blob/f72828b1963140a33111a18bb3c4c64ebac305bc/skills/engineering/tdd/SKILL.md); [trailofbits property-based-testing](https://github.com/trailofbits/skills/blob/149d7b21f4067765b82e67029730b42d228ef4b4/plugins/property-based-testing/skills/property-based-testing/SKILL.md) (concepts) | [SOURCES.md](skills/testing/SOURCES.md) |
| `backend` | [backendskills api-endpoint](https://github.com/globalmpc/backendskills/blob/f1e2139bb8ba98c6534b6af3fb63d1240dc9bfac/skills/api-endpoint/SKILL.md); AWS Builders' Library, RFC 9110/9457 | [SOURCES.md](skills/backend/SOURCES.md) |
| `database` | [supabase postgres-best-practices](https://github.com/supabase/agent-skills/blob/c9be0e931b7930f7d02126d04774d904c381e7d7/skills/supabase-postgres-best-practices/SKILL.md); [microsoft postgresql-best-practices](https://github.com/microsoft/postgres-skills/blob/eb191ef09bc0a71c64a3916e5ac9f094021e1c7e/plugin/skills/postgresql-best-practices/SKILL.md) | [SOURCES.md](skills/database/SOURCES.md) |
| `frontend` | [web-quality core-web-vitals](https://github.com/addyosmani/web-quality-skills/blob/afa8da942115f2961fdbfa80807ea0b232ff6c00/skills/core-web-vitals/SKILL.md); vercel-labs/agent-skills React rules, WCAG 2.2 | [SOURCES.md](skills/frontend/SOURCES.md) |
| `llm-feature` | [evals-skills error-discovery](https://github.com/ai-evals-course/evals-skills/blob/80d5f7b0127c7572ed9e9339937adbfd7240ffeb/skills/error-discovery/SKILL.md); OWASP LLM Top 10 | [SOURCES.md](skills/llm-feature/SOURCES.md) |
| `security` | [sentry secret-serialization](https://github.com/getsentry/skills/blob/a582c51ee29d0f35e6ac321340796f77d43da733/skills/secret-serialization/SKILL.md); [openai security-threat-model](https://github.com/openai/skills/blob/49f948faa9258a0c61caceaf225e179651397431/skills/.curated/security-threat-model/SKILL.md); OWASP ASVS | [SOURCES.md](skills/security/SOURCES.md) |
| `diagnose` | [mattpocock diagnosing-bugs](https://github.com/mattpocock/skills/blob/f72828b1963140a33111a18bb3c4c64ebac305bc/skills/engineering/diagnosing-bugs/SKILL.md); [superpowers systematic-debugging](https://github.com/obra/superpowers/blob/22f0b463e7a5e579904dd6211a520321035526f7/skills/systematic-debugging/SKILL.md); [trailofbits variant-analysis](https://github.com/trailofbits/skills/blob/149d7b21f4067765b82e67029730b42d228ef4b4/plugins/variant-analysis/skills/variant-analysis/SKILL.md) (concepts) | [SOURCES.md](skills/diagnose/SOURCES.md) |
| `refactor` | Fowler *Refactoring*, Beck *Tidy First?*, Feathers, Ousterhout, Tornhill; mattpocock/skills (concepts) | [SOURCES.md](skills/refactor/SOURCES.md) |
| `performance` | [addyosmani performance-optimization](https://github.com/addyosmani/agent-skills/blob/57d90c8b288b6d87787e6451f24af6e095ef4488/skills/performance-optimization/SKILL.md); [web-quality performance](https://github.com/addyosmani/web-quality-skills/blob/afa8da942115f2961fdbfa80807ea0b232ff6c00/skills/performance/SKILL.md) | [SOURCES.md](skills/performance/SOURCES.md) |
| `done` | [superpowers verification-before-completion](https://github.com/obra/superpowers/blob/22f0b463e7a5e579904dd6211a520321035526f7/skills/verification-before-completion/SKILL.md); [get-shit-done gsd-verifier](https://github.com/gsd-build/get-shit-done/blob/bdcaab2c752d9a33a1a1ca9acf3a3c81fb991815/agents/gsd-verifier.md); [P-Stack create-verification-skill](https://github.com/cursor/plugins/blob/eb55343ae3a4756eb49fee9367d1e870992414b4/pstack/skills/create-verification-skill/SKILL.md) | [SOURCES.md](skills/done/SOURCES.md) |
| `ship` | [openai gh-fix-ci](https://github.com/openai/skills/blob/49f948faa9258a0c61caceaf225e179651397431/skills/.curated/gh-fix-ci/SKILL.md); [sentry iterate-pr](https://github.com/getsentry/skills/blob/a582c51ee29d0f35e6ac321340796f77d43da733/skills/iterate-pr/SKILL.md); [trailofbits agentic-actions-auditor](https://github.com/trailofbits/skills/blob/149d7b21f4067765b82e67029730b42d228ef4b4/plugins/agentic-actions-auditor/skills/agentic-actions-auditor/SKILL.md) (concepts) | [SOURCES.md](skills/ship/SOURCES.md) |
| `operations` | [dash0 otel-instrumentation](https://github.com/dash0hq/agent-skills/blob/845df26b4c740839442050c99f6739bedcaec3e0/skills/otel-instrumentation/SKILL.md); [ollygarden otel-semantic-conventions](https://github.com/ollygarden/opentelemetry-agent-skills/blob/1d1d154e5e27ef43fb5d1027e330aa2d699c162a/skills/otel-semantic-conventions/SKILL.md); Google SRE books | [SOURCES.md](skills/operations/SOURCES.md) |

## Development

[.claude/CLAUDE.md](.claude/CLAUDE.md) has the skill standard, the checks and the eval pitfalls; [docs/MAINTENANCE.md](docs/MAINTENANCE.md) the owner-started upstream review.

## License

MIT. See [LICENSE](LICENSE).
