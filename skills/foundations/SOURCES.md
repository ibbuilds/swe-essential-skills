# Sources

Knowledge is rewritten in our own words. Nothing is copied verbatim.

| Source | License | Used for |
| --- | --- | --- |
| addyosmani/agent-skills, `ci-cd-and-automation` | MIT | CI runs the same commands as local, quality gates in the pipeline |
| addyosmani/agent-skills, `documentation-and-adrs` (README and agent-file guidance) | MIT | What belongs in docs for the next developer or agent |
| The Twelve-Factor App, factors II (dependencies), III (config), V (build/release/run), X (dev/prod parity) | public, concepts | Config from the environment, explicit dependencies, lockfile |
| OpenSSF Scorecard checks (Pinned-Dependencies, Token-Permissions, Branch-Protection, Dangerous-Workflow) | Apache-2.0, concepts | Action pinning, least-privilege token, `pull_request_target` caution, branch protection advice |
| GitHub Docs: workflow syntax, `GITHUB_TOKEN` permissions, setup-node caching (concepts) | vendor docs | Workflow rules in CI.md |
| DORA research, "Impact of Generative AI in Software Development" and State of AI-assisted Software Development (concepts) | public report, concepts | AI amplifies existing practices and foundations |
| Lauren Tan, P-Stack [`create-verification-skill`](https://github.com/cursor/plugins/blob/eb55343ae3a4756eb49fee9367d1e870992414b4/pstack/skills/create-verification-skill/SKILL.md) at eb55343 (2026-11-30) | MIT | RUN.md: a project-local recipe found from the repo (surface, run, drive, observe, isolate), launch to a usable state, readiness, stable handles, side effects as evidence, kill what you started, prove the recipe by one real run. Not adopted: the generated feature map, the maintenance loop and per-app skill names; a `verify` name fits Claude Code instead |
| Claude Code bundled `/run` skill (2.1.340) and the skills docs, "Run and verify your app" (read 2026-12-08) | vendor | `/run` reads project skills that launch the app; a project skill named `verify` is what the commit guidance and `/verify` look for |
| Registry and vendor docs checked at build time: npm (`typescript`, `@biomejs/biome`, `@types/node`), `actions/checkout`, `actions/setup-node` | n/a | Current versions used in the eval reference solutions |

## Upstream check 2026-12-05

Heads inspected are listed in `docs/research-heads.json` under `inspected_2026_12_05`. Permalinks are at the inspected revision. "Unchanged" means the file blob matches the revision recorded on 2026-10-22.

- addyosmani/agent-skills (MIT): [skills/ci-cd-and-automation/SKILL.md](https://github.com/addyosmani/agent-skills/blob/57d90c8b288b6d87787e6451f24af6e095ef4488/skills/ci-cd-and-automation/SKILL.md): changed: example workflows move to `actions/checkout@v6` and `setup-node@v6` tags (still tags, not SHAs), the rollback workflow passes its input through `env` instead of interpolating it into the script (shell injection), `--fix` passed through `npm run lint --`, and setup-node caches the package-manager cache, not `node_modules`; already covered: `ship` forbids interpolating workflow inputs into scripts and its CI rules cache through the setup action.
- addyosmani/agent-skills (MIT): [skills/documentation-and-adrs/SKILL.md](https://github.com/addyosmani/agent-skills/blob/57d90c8b288b6d87787e6451f24af6e095ef4488/skills/documentation-and-adrs/SKILL.md): changed: Documentation Drift section and append-only change logs (see the architecture check); not adopted: no failing case; `done` step 4 covers docs that name a change.
- docs/REFERENCES.md also lists cursor/plugins `pstack` for `foundations`; no specific file is named, so unverified.
- Twelve-Factor, OpenSSF Scorecard, GitHub docs, DORA, registry docs: not a repository; no check.
