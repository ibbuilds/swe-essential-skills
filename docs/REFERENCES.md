# References

Every external collection and methodology reviewed for this pack, what it contributed and why the rest was left out. Per-skill detail, with the exact files read, is in each `skills/<name>/SOURCES.md`. Revisions inspected for the first research pass are pinned in [research-heads.json](research-heads.json).

Rules for reuse: ideas are rewritten in our own words and kept only when a baseline run showed Claude missing them. CC-BY-SA (Trail of Bits), MPL (HashiCorp) and unlicensed sources contribute concepts only, cited. Popularity was a lead, never evidence.

## Skill collections

| Source | Used in | What we took | What we left and why |
| --- | --- | --- | --- |
| [obra/superpowers](https://github.com/obra/superpowers) | `done`, `testing`, `diagnose`, hook | Evidence before completion claims; excuse tables built from observed failures; a test seen failing before code; the session-start reminder | The ~500-word bootstrap and mandatory skill-check ritual (cut to one sentence); brainstorming and plan-execution workflow, which belongs to the user |
| [mattpocock/skills](https://github.com/mattpocock/skills) | `spec`, `tickets`, `architecture`, `testing` | Design interview with a recommended answer per question; tracer-bullet tickets; deep modules and "design it twice"; the ADR bar; mocking only at boundaries | Personal workflow glue and phase chaining |
| [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) | `done`, `performance`, `foundations`, `architecture` | Guards against skipped tests and lowered bars; keep-or-revert performance work; CI and ADR guidance; paired near-miss trigger evals | Broad lifecycle skills that restate what the model already does; the plugin doesn't need a skill per phase |
| [addyosmani/web-quality-skills](https://github.com/addyosmani/web-quality-skills) | `frontend`, `performance` | Core Web Vitals thresholds and causes, accessibility checks | Audit checklists run on every change |
| [cursor/plugins pstack](https://github.com/cursor/plugins/tree/main/pstack) | `performance`, `foundations` | Benchmark checklist, cheapest-first order, proving a check can fail, reply contracts | |
| [trailofbits/skills](https://github.com/trailofbits/skills) (CC-BY-SA, concepts only) | `deps`, `diagnose`, `testing`, `security`, `ship` | "Unknown is not clean"; the revert arm when proving a fix; copies of a bug; property-based and mutation testing; agentic Actions auditing; sharp edges | Full audit ceremonies for routine edits |
| [getsentry/skills](https://github.com/getsentry/skills) | `security`, `ship` | Secret serialization, Actions security review, PR iteration | |
| [openai/skills](https://github.com/openai/skills) | `security`, `ship` | Threat-model structure, CI log repair | Provider-specific helpers |
| [hamelsmu/evals-skills](https://github.com/hamelsmu/evals-skills) | `llm-feature` | Error analysis before evals, binary judges validated against labels, held-out comparisons, RAG evaluation | |
| [vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills) | `frontend` | React async waterfalls, barrel imports, re-render and hydration rules | Next.js specifics as universal rules |
| [supabase/agent-skills](https://github.com/supabase/agent-skills), [microsoft/postgres-skills](https://github.com/microsoft/postgres-skills), [globalmpc/backendskills](https://github.com/globalmpc/backendskills) | `database`, `backend` | Pooling and prepared statements, `SKIP LOCKED`, advisory locks, RLS performance, keyset pagination, migration and data-integrity rules | Vendor setup |
| [dash0hq/agent-skills](https://github.com/dash0hq/agent-skills), [ollygarden/opentelemetry-agent-skills](https://github.com/ollygarden/opentelemetry-agent-skills) | `operations` | Span, metric and log rules; sensitive data out of telemetry; semantic conventions | Vendor backends |
| [hashicorp/agent-skills](https://github.com/hashicorp/agent-skills) (MPL, concepts only) | `ship` | Plan/mock tests separate from apply tests | Terraform as a default |
| [cloudflare/security-audit-skill](https://github.com/cloudflare/security-audit-skill) | `security` | Source-grounded findings, explicit coverage | Multi-agent audit machinery for routine changes |
| [anthropics/skills](https://github.com/anthropics/skills) | `done` | Owning long-running server processes during UI checks | Built into Claude Code (`run`, `claude-api`) |
| [michaelshimeles/skills](https://github.com/michaelshimeles/skills) (mixed licenses, concepts only) | `done` | Evidence attributed to the build actually exercised | |
| [jpcaparas/skills](https://github.com/jpcaparas/skills) | `testing` | Keep concrete failing inputs, not only a seed | |

## Workflow frameworks

Reviewed and not adopted as workflows. The user controls the order of work; these frameworks prescribe it.

| Source | Verdict |
| --- | --- |
| [GitHub Spec Kit](https://github.com/github/spec-kit), [OpenSpec](https://github.com/Fission-AI/OpenSpec) | Cross-artifact consistency and explicit behavior deltas inform `spec`. The phase commands are not reproduced. |
| [GSD](https://github.com/open-gsd/gsd-core) (successor of the archived get-shit-done) | Its verifier's "fixture must not do the real entry path's setup" check informs `done`. Phase orchestration left out. |
| [BMAD Method](https://github.com/bmad-code-org/BMAD-METHOD), [wshobson/agents](https://github.com/wshobson/agents) | Persona agents and agile ceremonies; no mechanism found that improved an outcome here. |
| [HumanLayer](https://github.com/humanlayer/advanced-context-engineering-for-coding-agents) | Research-plan-implement context discipline; handoffs belong to pm-essential-skills (`pause`). |
| [GStack](https://github.com/garrytan/gstack), [Compound Engineering](https://github.com/EveryInc/compound-engineering-plugin) | Role-based review and plan/work/review/compound loops. Their review and QA steps overlap built-in `/code-review`, `/verify` and `run`; capturing lessons overlaps pm-essential-skills (`never-again`). |
| [Ponytail](https://github.com/DietrichGebert/ponytail), Karpathy guidelines | Restraint and minimal diffs. Claude already scored 1.00 on scope and reuse cases without a skill (`scope-behavior-1`, `reuse-behavior-1`), so no skill was built. |
| Loopkit, QStack, Interlock | Supplied as leads; no public implementation was found to inspect. |

## Engineering methodology

| Source | Used in |
| --- | --- |
| Google SRE book and workbook | `operations` (SLO alerting, postmortems) |
| Software Engineering at Google; Google Testing Blog | `testing` |
| AWS Well-Architected (performance and sustainability pillars) | `architecture` |
| DORA research | `foundations` |
| OWASP Top 10, ASVS 5.0, Cheat Sheets, Top 10 for LLM Applications | `security`, `llm-feature` |
| OpenSSF Scorecard; npm, pnpm, Dependabot and Renovate docs; "We Have a Package for You!" (USENIX Security 2025) | `deps`, `foundations` |
| WCAG 2.2, WAI-ARIA Authoring Practices, web.dev | `frontend` |
| The Twelve-Factor App | `foundations`, `architecture` |
| Ousterhout, *A Philosophy of Software Design*; Fowler, *Refactoring* | `architecture`, `refactor` |
| PostgreSQL, OpenTelemetry, Prometheus, Docker and GitHub Actions documentation | `database`, `operations`, `ship` |
| Simon Willison, "the lethal trifecta" | `security`, `llm-feature` |
