# Sources

Not linked from `SKILL.md`. Text is rewritten in our own words; nothing is copied.

| Source | License | Used for |
| --- | --- | --- |
| Legacy suite `swe-essential-skills-software-delivery` (this repo, commit 35cc01c: `SKILL.md`, `references/rollout-and-recovery.md`, `references/infrastructure.md`, `references/configuration-baselines.md`, `references/pr-convergence.md`) | MIT (this repo) | Recovery path choice (revert, disable, roll forward, restore), compatibility of coexisting versions, unknown outcome after a lost deploy response, drain with work in flight, IaC plan/apply discipline, drift classification, baseline and status accounting, required-check semantics |
| Legacy suite `swe-essential-skills-platform-engineering` (commit 35cc01c) | MIT (this repo) | Circular bootstrap dependencies, environment and ownership handoff |
| Previous `ship` skill (this repo, v1.0.0) | MIT | PR body with a verification table of what ran, fix CI at the cause, rollback written before deploy |
| openai/skills `gh-fix-ci` | Apache-2.0 | Locate failing checks with `gh`, read the failing job log, treat non-GitHub-Actions checks as external |
| getsentry/skills `iterate-pr` | Apache-2.0 | Converging a PR: separate pending, flaky, real failures and review feedback |
| trailofbits/skills `agentic-actions-auditor` | CC BY-SA 4.0 (concepts only, no text adapted) | Env-var intermediary into agent prompts, tool allow-lists that can still leak, sandbox-off flags, wildcard user allow-lists, trusted-actor gating (`SKILL.md` read; `IAC.md` plan/state guidance is from the legacy suite and general Terraform practice, no HashiCorp skill text used) |
| GitHub documentation: "Security hardening for GitHub Actions", "Using `GITHUB_TOKEN`", OIDC | CC BY 4.0 (concepts) | SHA pinning, least-privilege `permissions`, script injection through `${{ }}`, `pull_request_target`, environments, OIDC |
| Docker documentation: build best practices, multi-stage builds, BuildKit secrets and cache mounts | Apache-2.0 (concepts) | Image rules in `CONTAINERS.md` |

Eval cases: `ship-behavior-1` and `-2` migrated; `ship-behavior-3` (GitHub Actions workflow, static check) and `-4` (Dockerfile, static check) are new.

## Upstream check 2026-12-05

Heads inspected are listed in `docs/research-heads.json` under `inspected_2026_12_05`. Permalinks are at the inspected revision. "Unchanged" means the file blob matches the revision recorded on 2026-10-22.

- openai/skills (Apache-2.0, per-skill `LICENSE.txt` verified): [skills/.curated/gh-fix-ci/SKILL.md](https://github.com/openai/skills/blob/49f948faa9258a0c61caceaf225e179651397431/skills/.curated/gh-fix-ci/SKILL.md): unchanged since last inspection.
- getsentry/skills (Apache-2.0): [skills/iterate-pr/SKILL.md](https://github.com/getsentry/skills/blob/a582c51ee29d0f35e6ac321340796f77d43da733/skills/iterate-pr/SKILL.md): no recorded revision to compare; change since last inspection unverified.
- trailofbits/skills (CC-BY-SA-4.0, concepts only): [plugins/agentic-actions-auditor/skills/agentic-actions-auditor/SKILL.md](https://github.com/trailofbits/skills/blob/149d7b21f4067765b82e67029730b42d228ef4b4/plugins/agentic-actions-auditor/skills/agentic-actions-auditor/SKILL.md): unchanged since last inspection.
- docs/REFERENCES.md also lists hashicorp/agent-skills (MPL-2.0, concepts only) for `ship`: head moved from f706481 to 5e30fa5 (two commits, Agent Plugins manifests and a tfpolicy update); the file used is not named in SOURCES, so unverified. A candidate is `plugins/terraform/skills/provider-test-patterns/SKILL.md`, which no commit has touched since the recorded revision.
- Legacy suite, previous `ship` skill, GitHub and Docker documentation: not a repository; no check.
