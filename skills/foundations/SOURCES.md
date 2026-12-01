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
