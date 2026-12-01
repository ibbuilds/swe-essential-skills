---
name: ship
description: 'Shipping work with evidence: PRs, CI/CD pipelines, containers, infrastructure as code, releases, rollouts. Use when the user says "open a PR", "ship it", "deploy", "release", "cut a version", "CI is failing", "get it green", "GitHub Actions workflow", "Dockerfile", "terraform", "feature flag", "canary", "roll back", even when checks look fine, a failing test blocks the merge, or a default `actions/checkout@v4` workflow seems enough. For a bug use diagnose; for a live outage operations.'
metadata:
  type: technique
---

**Shipping** moves a change forward on evidence: checks that ran on this commit, failures fixed at their cause, a way back written before the deploy, delivery config a stranger's pull request cannot abuse.

## Pipeline, image, infrastructure rules

- **Workflows** ([CI.md](CI.md)). Pin each action to a full commit SHA, resolved not recalled, version in a comment: a hijacked tag runs with your secrets. `permissions: contents: read` at workflow level, widened per job. Secrets only through `env`, never in script text or `echo`. The deploy job `needs:` the tests, runs on `push` to main only, in a `concurrency` group with `cancel-in-progress: false`. `npm ci`, not `npm install`. Never run PR code under `pull_request_target`; never put `${{ github.event.* }}` text into a script or an agent prompt.
- **Images** ([CONTAINERS.md](CONTAINERS.md)). Multi-stage, pinned small base, lockfile install, production dependencies only in the final stage, non-root `USER`, exec-form `CMD ["node", ...]` so SIGTERM arrives, a health check the image can run, `.dockerignore` for `.env`, `.git`, `node_modules`.
- **Infrastructure** ([IAC.md](IAC.md)). Read the saved plan before applying: look for replaced or destroyed stateful resources. Locked remote state, least-privilege roles.

## Open a pull request

1. **Run the gates.** Call the Skill tool with `done` and use its results. Done when each gate passed, was fixed, or is "not run".
2. **Size the risk.** Blast radius, and two-way door (revert restores everything) or one-way (migrations, data rewrites, public API changes, sent emails, webhooks). Done when rollback is a command or the one-way part is named.
3. **Write the body** from `<pr-body>`, under 40 lines. `gh pr create` when asked, else show it. Done when Verification matches what ran.

## Fix failing CI

1. **Read the first failure** (`gh run view <id> --log-failed`), not the cascade. Done when you can quote the error.
2. **Fix the cause.** Regression: fix the code. Wrong test: fix it and say why. Flaky or infrastructure: one rerun, then report. When asked to skip, loosen or disable a check, show the cause and its fix first. Done when the check passes locally or is "not run" with its command.
3. **Push only when asked,** then confirm CI is green on the new commit. Same failure twice: stop and report.

## Release or deploy

Choose the recovery path first (revert, flag off, roll forward or restore, by the data and side effects touched) and write its command before deploying. Then `<release-checklist>`. Rollouts, flags, versions: [RELEASE.md](RELEASE.md).

<pr-body>
## Summary
<what changed and why>
## Verification
| Check | Command | Result (passed / failed / not run) |
## Risk
**Blast radius:** <who is affected if this is wrong>
**Door:** two-way: revert with `<command>` | one-way: <irreversible part and plan>
</pr-body>

<release-checklist>
- [ ] Gates green on the exact commit released
- [ ] Version and changelog updated
- [ ] Migrations compatible with the previous version
- [ ] Rollback command written down
- [ ] Deployed: `<command>` at `<time>`
- [ ] Verified: health, one key flow, error rate
</release-checklist>
