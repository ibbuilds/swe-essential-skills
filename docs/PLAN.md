# SWE Essential Skills: direction and implementation plan

Date: 2026-11-30. Base: `feat/v2-skills` at `45195f0` (PR #52). This plan comes from reading the current branch, PRs #52 and #53, the legacy suite at `35cc01c`, about 25 external skill collections (local clones in `E:\projects\_research\pm-essential-skills` plus GitHub), current Claude Code and Agent Skills docs, and published evidence on where coding agents fail. Everything below that comes from a vendor or a self-reported benchmark is labeled that way.

## 1. Findings

### Current state

- **`main` (v1.0.0, PRs #48–#50) is obsolete.** PR #52 replaces it. Of the 17 skills built along the way, 12 kept a measured gain over Claude Opus 5.5 with Claude Code's built-in skills available, and 5 were removed because they showed none. The method behind this, EvalGate (write the case, run the baseline, add text only when the baseline fails), puts this pack ahead of every reference collection except ponytail and gstack on evidence.
- **PR #53 duplicates a change already in #52** (`displayName`). Close it.
- **The legacy 18-skill suite never beat a baseline.** Its own docs say "no incremental quality or efficiency benefit was established." It held about 45k words, much of it hedged meta-prose. It does contain a few specific expert sections that were never tested against a baseline (section 3).
- **Where the evals are weak:**
  1. *Format, not outcome.* Many graders check that Claude followed the skill's own format, which is circular. For example, `spec-behavior-1/question-round` checks for "1–4 questions with a recommendation". Only `diagnose`, `done`, `perf` and `tdd` have outcome graders (hidden tests and mutants).
  2. *Too small.* Each skill has 1–5 cases at 3 runs per arm, so a 0.17 difference is a single grader in a single run.
  3. *One configuration.* Every run used one model (Opus 5.5), with the author's global `CLAUDE.md` loaded in shell trials and mostly JS fixtures.
  4. *Hooks untested in the main runner.* `claude plugin eval` doesn't run plugin hooks, so the SessionStart hook is measured only in shell trials.
  5. *No cost data.* Cost, tokens and latency per arm are not reported, although the philosophy depends on them.
  6. *No real browser.* No eval drives one.
  7. *No end-to-end case.* Nothing runs a workflow across several skills.
- **The `db-migration` baseline pass (6/6) used weak graders.** globalmpc/backendskills used hidden behavioral checks (a rolling deploy, 20 concurrent buyers) on Sonnet and Haiku 5.5 and saw critical mistakes drop from 25/150 to 2/150. Most of that came from `rename-column` and `login-rate-limit`. That result is self-reported and on smaller models than ours, but it is reason enough to re-test this area properly.
- **Tooling** is Python (`lint_skills.py`, `shell_trial.py`, unittest, PyYAML). PM Essential Skills has already moved to TypeScript (Node ≥22.18 native type stripping, `node --test`, `tsc`, a dependency-free `yaml-subset.ts`, `eval-summary.ts`). The two repos should share the same pattern.

### What the outside evidence says

- **Agents fail on:**
  - verification honesty: phantom changes in PR descriptions (MSR 2026), test tampering (NIST CAISI)
  - reuse and consolidation: duplication up and moved lines down sharply in 2026 (GitClear, a vendor)
  - security defaults: 45% of samples failed, flat across model generations (Veracode, a vendor)
  - stale external facts: 5%+ of suggested packages hallucinated (USENIX Sec '25)
  - unrequested scope, and large PRs that get rejected
  - optimizing without measuring
- **Agents are already good at:** local correctness, idioms, CRUD, boilerplate, docs, and reviewing when explicitly asked.
- **DORA 2024/2025:** AI amplifies whatever foundation is there. Without fast tests and CI, extra change volume turns into instability.
- **Effect sizes are small.** gstack reported a null result on 100 real tasks (58 fixed with it vs 61 of 99 without). Superpowers' own eval found the baseline already did the right thing 25/25. Ponytail's A/B (−53% code, a higher test rate, self-reported) is the one large effect, and it comes from a *simplicity constraint*, not a process ritual.
- **Patterns to avoid,** each with evidence:
  - invoke-a-skill-before-every-response rituals (Superpowers)
  - persona and role-play stacks (gstack, BMAD, GSD)
  - sprawl: 50–330 skills (ECC, GSD, Loopkit)
  - skills of 3–8k words (gstack, Superpowers)
  - document trails that go stale (spec-kit, GSD)
  - unverifiable principle lists (pstack, Karpathy)

### Platform facts that change the design (verified in docs 2026-11-30)

- Frontmatter supports `paths` (a skill is listed only when matching files exist), `when_to_use`, `context: fork`, `model`, `effort` and skill-scoped `hooks`.
- The skill listing gets 1% of the context window, and the least-used descriptions drop first when it overflows. Every added skill makes room for the others tighter.
- Portable across Agent Skills clients: `name`, `description` (≤1024 chars), `license`, `compatibility`, `metadata` and the body. Everything else is Claude Code-only.
- Plugin hooks can be `command`, `http`, `prompt` or `agent`, with `if:` filters. The recommendation is zero-dependency ESM run with exec-form `node`.
- `claude plugin eval` has no command graders and doesn't run hooks. Native Windows has no sandbox, so `shell_trial` stays necessary.

## 2. Principles for the target collection

1. **A skill must earn its place** with a measured gain on an outcome grader, not a format grader, against Claude Code with its built-ins. A tie is kept only as evidence when another case shows a gain.
2. **Amplify, don't restrict.** Skill text carries expertise, judgment calls and reporting contracts that a strong model wouldn't produce by default. Iron laws and excuse tables stay only in discipline skills, and only where a baseline showed the matching excuse.
3. **Deterministic checks belong to mechanisms.** A diff pattern, a stale gate or a registry lookup goes in a hook or CI (`docs/RUNTIME.md`). Skill text for such a check is temporary.
4. **Simplicity and sustainable performance throughout.** `perf` is not the only owner. Every build skill favors the smallest change that fully solves the problem, reuse before new code, and no unneeded dependency or abstraction. This is ponytail's measured effect, adopted as a shared line rather than an always-on mode.
5. **Expertise is loaded only where it applies.** Use `paths` and branch files so domain knowledge costs nothing in repos that don't need it.
6. **Recommend, don't copy, what vendors maintain.** React/Next.js (Vercel), Postgres/Supabase, Cloudflare, Terraform and MCP building have dense, maintained vendor skills. The README points to them.

## 3. Target skill collection

The lifecycle is covered without a fixed sequence. Bold entries are changes from the current set. Every "new" or "candidate" skill goes through EvalGate before it ships. If its baseline passes, it is recorded as `baseline-only` and not built.

| Phase | Skill | Status | Change |
| --- | --- | --- | --- |
| Specify | `spec` | keep | Replace the format graders with an outcome grader: an implementer subagent builds from the spec, and hidden acceptance tests count the wrong guesses. |
| Specify | `decide` | keep | Add a fresh-context challenge of the recommendation for one-way doors (Addy Osmani's doubt-driven-development) only if a case shows the baseline missing a blocker. |
| Plan | `tickets` | keep | Add an outcome grader: ticket 1 is buildable alone (a hidden check that it runs end to end). |
| Build | `tdd` | keep | Optional branch file `TESTING.md`: property-based and mutation testing, plus "an expected rejection must fail when the call succeeds" (legacy verification reference; Trail of Bits concepts rewritten originally, since their text is CC-BY-SA). |
| Build | **`data-safety`** (new) | candidate | Code that writes persistent data or exposes it: migrations on live tables (expand/contract, `CONCURRENTLY` outside a transaction, `lock_timeout`, INVALID indexes), concurrent writes (a conditional update plus row count, unique constraints over check-then-insert), idempotency keys and fencing for retried and duplicated delivery, caller-scoped authorization (404 for another tenant's row), and restore and reconciliation. Sources: globalmpc/backendskills (MIT), legacy backend and data references, Supabase RLS gotchas (MIT). `paths:` covers migrations, models and API routes. |
| Build | **`frontend`** (new) | candidate | UI work verified in a real browser: loading, empty and error states, keyboard and labels (WCAG 2.2 AA), CWV measured rather than guessed, and async ownership (stale responses, optimistic rollback, non-idempotent double submit, from the legacy client reference). Absorbs `done/UI.md`. `paths:` covers tsx/jsx/vue/svelte/html/css. It ships only if a Chrome DevTools-driven case beats the baseline. |
| Build | `llm-feature` | keep, extend | Add `TOOLS.md`: model-tool trust boundaries (actor, tenant and scope from trusted context, never from model arguments; read-only fetches can leak data through their arguments; OWASP LLM Top 10 excessive agency). Deepen `EVALS.md` with judge validation (Hamel Husain/ai-evals-course: binary judges, train/dev/test splits, TPR/TNR). |
| Build | `deps` | keep | Registry check moves to a hook once RUNTIME #4 ships. |
| Build | **`foundations`** (new) | candidate | New repo or a repo missing basics: a one-command setup, test, typecheck, lint and build; CI on PRs; pinned lockfile and actions; `.env.example`; and a short `CLAUDE.md` listing the commands. DORA's amplifier finding is the reason. It is built only if the baseline, asked to "start a project", leaves these out. |
| Debug | `diagnose` | keep | Recover the "search for copies with a known-positive control" detail if the copies case still misses. |
| Improve | `refactor` | keep | none |
| Improve | `perf` | keep | Link to vendor skills for web perf (Addy Osmani web-quality-skills) and Postgres. |
| Verify | `done` | keep | Remove lines as RUNTIME mechanisms ship (lowered bar, stale gates). |
| Deliver | `ship` | keep | Add a rollout decision (revert vs flag-off vs roll forward vs restore) from the legacy delivery reference, plus AI-in-CI injection checks for workflows that run agents (concepts from Trail of Bits agentic-actions-auditor, rewritten originally). |
| Operate | `incident` | keep | Test an observability case: add instrumentation as part of mitigation. Instrumentation guidance (span naming, cardinality, PII redaction) goes into a branch file only if that case fails. |

**Result:** 12 skills today. 15 at most if all three candidates beat the baseline, and the realistic expectation is 13–14.

**Left to Claude Code or other packs, kept as `baseline-only` evidence:** code review (`/code-review`), security review (`/security-review`, plus the write-path security inside `data-safety`), simplify, run/verify, merge conflicts, adding tests, review feedback, scope control, reuse, handoff/retro/lessons (`pm-essential-skills`: pause, never-again), planning and stress-tests (`plan-first`, `challenge`), and fact-checking (`verify` in PM).

**Rejected:** personas, mandatory pre-response skill calls, per-task planning documents, generic architecture, infra and platform skills (baseline-strong; `decide` already carries the constraint-reading that measured a gain), a standalone a11y or OWASP skill (generic content that duplicates built-ins), and Terraform and deploy wrappers (vendors maintain them).

**Boundaries.** PM owns discovery, high-level plans, critique, handoff, lessons, writing and fact-checking. SWE owns everything from the technical spec onward. Where they meet, the code-specific skill wins, as today. Design Essential Skills will own visual methodology. `frontend` keeps only implementation, accessibility and functional verification. CC Optimizer remains independent. It already blocks unbacked "done" claims, so the SWE runtime hooks must be harmless when both run (report-only, no double blocking).

## 4. Architecture and repository changes

- **Plugin stays.** Skill frontmatter uses portable fields first. Claude Code-only fields (`paths`, `disable-model-invocation`) are allowed where they measurably help, and are documented as such in the README.
- **Hooks.**
  - Keep the measured SessionStart line; extend it to name `data-safety` and `frontend` only if their activation evals need it.
  - Ship RUNTIME items #2 (lowered-bar diff scan) and #3 (leftover `[DEBUG-` tags) as TypeScript hooks that are **report-only, local and quick (sub-second)**, with false-positive fixtures and an env opt-out. They replace the matching `done` and `diagnose` lines only after their evals hold.
  - Keep #1 (stale gates) and #6 (UI evidence) out of this plugin, because CC Optimizer already enforces completion evidence and two blockers would conflict. Record that decision in RUNTIME.md.
  - #4 (registry check) comes in a later phase. It needs network access and parsers for each ecosystem.
- **Tooling in TypeScript**, mirroring `pm-essential-skills`:
  - `scripts/lint.ts` and `scripts/shell-trial.ts`
  - `scripts/yaml-subset.ts`, copied in, not a dependency
  - `scripts/eval-summary.ts`, which writes a committed `evals/RESULTS.md`
  - tests under `node --test`
  - `tsc --noEmit`, with Biome only if PM adopts it
  - dev dependencies: `typescript` and `@types/node`
  - Remove Python, `requirements-dev.txt`, `__pycache__` and `.pytest_cache`.
  - CI switches to `setup-node`.
- **Cleanup.**
  - Prune `evals/results/` (28 MB, ignored, kept locally) after summarizing it into `RESULTS.md`.
  - Delete stray `fix-*`/`probe-*` result files from the documented record.
  - Move `handoff-behavior-1`, `review-feedback-behavior-2` and `security-behavior-*` under the `baseline-only` tag consistently.
- **Docs.**
  - `README.md`: purpose, collection, boundaries, install, results from `RESULTS.md` only, limits, and recommended vendor skills.
  - `docs/EVALS.md`: methodology, moved out of `.claude/CLAUDE.md`, which keeps only the authoring rules.
  - `docs/REFERENCES.md`: provenance per skill with pinned commits, recovering `docs/research-heads.json` from `35cc01c` and adding this round's sources and licenses.
  - `docs/RUNTIME.md`: updated with what shipped.
  - This plan is deleted once it is done.

## 5. Evaluation upgrades (EvalGate v2)

1. **Outcome graders on every behavior case.** At least one grader per case judges the software or the user's result: hidden tests, mutants, a command, or a judge on the produced file. Format graders may stay as secondary graders. Rewrite the `spec`, `tickets`, `decide`, `ship`, `incident` and `llm-feature` cases.
2. **Sample size.** At least 3 behavior cases per skill and 5 runs per arm for any keep/cut decision. Report win/tie/loss per case and treat deltas within one run as ties.
3. **Coverage.**
   - Fixtures in at least two stacks (TS and Python; Go for `data-safety`).
   - A model matrix: Opus 5.5 for gating, then Sonnet 5.5 and Haiku 5.5 before 1.0. A skill that costs a strong model quality is cut or scoped.
   - A clean-HOME arm in shell trials, so the author's `CLAUDE.md` doesn't leak into results.
4. **Cost.** Report tokens, list-price cost and wall time per arm, and per skill the listing cost from `/skill-doctor`. A gain that costs more than it saves is reported as a trade-off.
5. **Activation.**
   - A held-out trigger set, written before any description tuning.
   - A collision matrix with PM Essential Skills and the built-ins loaded.
   - Hook-on activation measured in shell trials.
6. **End to end.** Two scenarios, a small web API and a CLI, built with spec → tickets → tdd → done → ship. Hidden acceptance tests, mutants and a code-size and duplication measurement compare with and without.
7. **Browser.** One `frontend`/`done` case driven through Chrome DevTools MCP in a shell trial.
8. **Regression.** Rerun all `baseline-only` cases on each model change, and cut any skill the baseline has caught up with.
9. **Real-project trial.** Before 1.0, use the pack on two of the author's own projects and log every misfire, skipped skill and token cost in `docs/FIELD.md`.

## 6. Implementation phases

Each phase ends with lint, tests, `plugin validate`, and a reviewable PR. Eval spend uses `--max-cost-usd` and runs only the changed cases.

| # | Phase | Done when | Est. eval spend |
| --- | --- | --- | --- |
| 0 | Close #53, merge-ready #52 kept as base; this plan committed | #53 closed with a note | 0 |
| 1 | TS tooling migration (lint, shell-trial, yaml-subset, eval-summary, tests, CI); Python removed | `npm run typecheck && npm test && npm run lint` pass; CI green; same lint findings as the Python version on the current tree | 0 |
| 2 | EvalGate v2 infrastructure: clean-HOME arm, cost capture, `RESULTS.md` generation, outcome-grader rewrites for the 6 skills, held-out triggers, collision matrix | Every behavior case has an outcome grader; `RESULTS.md` regenerated | ~$60 |
| 3 | Re-baseline all 12 at 5 runs, Opus 5.5 | Each skill keeps a gain on an outcome grader or is cut/rewritten | ~$80 |
| 4 | Candidates: write `data-safety`, `frontend`, `foundations` cases with hidden behavioral checks; run baseline only | Each candidate is either `baseline-only` or has a recorded baseline failure | ~$40 |
| 5 | Build the candidates that failed baseline; skill extensions (`tdd/TESTING.md`, `llm-feature/TOOLS.md` + EVALS depth, `ship` rollout + CI-agent checks) each with its own case | Each new line moves an eval; removal ablation done | ~$60 |
| 6 | Runtime hooks #2 and #3 in TS, report-only, with FP fixtures; remove the backed skill lines | Hook tests pass; `done`/`diagnose` evals hold without those lines | ~$15 |
| 7 | End-to-end scenarios, browser case, model matrix (Sonnet, Haiku) | Results in `RESULTS.md`, regressions addressed | ~$70 |
| 8 | Docs: README, EVALS, REFERENCES (provenance + licenses), RUNTIME; real-project field trial | Field log covers two projects; README claims trace to `RESULTS.md` | ~$0 |
| 9 | Release 1.0.0 from `main` | Tag, changelog, marketplace install verified on a clean machine | 0 |

Total estimated eval spend is about $325 at list price. Phases 1, 4 and 6 can run in parallel. Phases 3, 5 and 7 depend on phase 2.

## 7. Risks and open points

- **Self-reported external numbers** (backendskills, ponytail) only justify running *our* baseline, never a claim in our README.
- **Listing budget.** Each new skill dilutes activation for the others. Watch the collision matrix after phase 5.
- **CC Optimizer overlap.** Keeping the runtime hooks report-only avoids double blocking. If CC Optimizer is absent, completion gating stays with the `done` text.
- **Licenses.** Trail of Bits (CC-BY-SA) and HashiCorp (MPL) are cited, not adapted. MIT and Apache sources are adapted with attribution in `REFERENCES.md`. Karpathy (no license) and michaelshimeles (no license) are not reused.
- **Windows-first eval harness.** `shell-trial.ts` also has to run on Linux CI for the hook tests. Model-backed trials stay local.
