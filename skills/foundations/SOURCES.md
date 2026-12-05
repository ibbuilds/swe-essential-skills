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
| Registry and vendor docs checked at build time: npm (`typescript`, `@biomejs/biome`, `@types/node`), `actions/checkout`, `actions/setup-node` | n/a | Current versions used in the eval reference solutions |

## Upstream check 2026-12-05

Heads inspected are listed in `docs/research-heads.json` under `inspected_2026_12_05`. Permalinks are at the inspected revision. "Unchanged" means the file blob matches the revision recorded on 2026-10-22.

- addyosmani/agent-skills (MIT): [skills/ci-cd-and-automation/SKILL.md](https://github.com/addyosmani/agent-skills/blob/57d90c8b288b6d87787e6451f24af6e095ef4488/skills/ci-cd-and-automation/SKILL.md): changed: example workflows move to `actions/checkout@v6` and `setup-node@v6` tags (still tags, not SHAs), the rollback workflow passes its input through `env` instead of interpolating it into the script (shell injection), `--fix` passed through `npm run lint --`, and setup-node caches the package-manager cache, not `node_modules`; already covered: `ship` forbids interpolating workflow inputs into scripts and its CI rules cache through the setup action.
- addyosmani/agent-skills (MIT): [skills/documentation-and-adrs/SKILL.md](https://github.com/addyosmani/agent-skills/blob/57d90c8b288b6d87787e6451f24af6e095ef4488/skills/documentation-and-adrs/SKILL.md): changed: Documentation Drift section and append-only change logs (see the architecture check); not adopted: no failing case; `done` step 4 covers docs that name a change.
- docs/REFERENCES.md also lists cursor/plugins `pstack` for `foundations`; no specific file is named, so unverified.
- Twelve-Factor, OpenSSF Scorecard, GitHub docs, DORA, registry docs: not a repository; no check.
