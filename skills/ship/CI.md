# CI/CD pipelines

Written for GitHub Actions; the same ideas apply to GitLab CI and others.

## Workflow shape

```yaml
on:
  pull_request:
  push:
    branches: [main]
permissions:
  contents: read
concurrency:
  group: ci-${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: ${{ github.event_name == 'pull_request' }}
jobs:
  test:
    runs-on: ubuntu-latest
    timeout-minutes: 10
    steps:
      - uses: actions/checkout@<40-hex sha> # v4.x.y
        with: { persist-credentials: false }
      - uses: actions/setup-node@<40-hex sha> # v4.x.y
        with: { node-version-file: .nvmrc, cache: npm }
      - run: npm ci
      - run: npm test
  deploy:
    needs: test
    if: github.event_name == 'push' && github.ref == 'refs/heads/main'
    environment: production
    concurrency: { group: deploy-production, cancel-in-progress: false }
    runs-on: ubuntu-latest
    steps:
      - run: ./scripts/deploy.sh production
        env:
          DEPLOY_TOKEN: ${{ secrets.DEPLOY_TOKEN }}
```

## Supply chain

- **Pin to a full commit SHA**, with the human version in a trailing comment. A tag such as `@v4` can be moved, and several real compromises ran attacker code in every consumer's pipeline that way. Resolve the SHA, do not recall it: `gh api repos/<owner>/<repo>/commits/<tag> --jq .sha`, or `git ls-remote <url> <tag>^{}` for an annotated tag. A SHA you cannot verify is a reason to say so in the reply, not to guess. Let Dependabot or Renovate bump pinned SHAs.
- Prefer few, well-known actions; read the source of any that handles secrets or deploys. A plain `run:` line is often safer than a marketplace action.
- Install with the lockfile (`npm ci`, `pip install --require-hashes`, `go mod download` with `go.sum`). `npm install` can rewrite the lockfile and resolves new versions mid-pipeline.

## Permissions and secrets

- `permissions:` is least-privilege per workflow, widened per job. Without the block the token gets the repository default, which may be write. Typical widenings: `pull-requests: write` to comment, `packages: write` to push an image, `id-token: write` for OIDC.
- Prefer **OIDC federation** to the cloud over stored long-lived keys: the deploy job exchanges its short-lived token for a role scoped to one environment.
- Secrets reach scripts through `env:` on the step that needs them, not workflow-wide. Never put `${{ secrets.X }}` inside script text (it lands in the process list and in `set -x` traces) and never echo one; masking is best-effort and defeated by any transformation (base64, splitting).
- Use **environments** with required reviewers and environment-scoped secrets for production. Secrets are not passed to workflows triggered from forks; do not work around that.
- `persist-credentials: false` on checkout unless a later step pushes; the token otherwise stays in `.git/config` for every later step.

## Untrusted input

- **`pull_request_target` and `workflow_run`** run with write token and secrets in the base repository's context. Never check out, build or run the PR's code in them. Safe pattern: an unprivileged `pull_request` workflow builds and uploads an artifact; a privileged workflow only reads validated data from it.
- **Script injection.** `${{ github.event.pull_request.title }}`, `.body`, `head_ref`, branch names, commit messages, issue and comment text are attacker-controlled; interpolated into `run:` they execute. Pass them as `env:` and quote the shell variable: `env: { TITLE: "${{ github.event.pull_request.title }}" }` then `echo "$TITLE"`.
- Self-hosted runners on public repositories execute strangers' pull requests on your machine; use ephemeral runners or keep them off public repos.
- **Caches** written by untrusted runs must not be restored in a job holding secrets or deploying. Key caches on the lockfile hash; a cache miss must never change behavior.

## AI and agent steps in CI

An LLM step that reads a PR, issue or comment follows instructions inside that text. When the step also has write permission, secrets or a shell tool, a stranger's comment becomes code execution.

- Treat every field from the event (title, body, comments, branch names, changed file contents) as hostile text, wherever it enters the prompt. Moving it through an `env:` block removes the visible `${{ }}` from the prompt line but the agent still receives it; reviewers who grep only for direct expressions miss this. Labelling it "data" in the prompt reduces risk and does not remove it, so limit what a hijacked agent can do.
- Give the agent job `contents: read` and no secrets. Restrict its tools: no shell, or a narrow allow-list. Even an allowed `echo` can leak the environment via `$(env)`, and flags such as full-access sandboxes, `Bash(*)` or "yolo" modes switch the protection off. Trigger it only for trusted actors (`author_association` of OWNER, MEMBER, COLLABORATOR) or behind an environment approval, never with a wildcard user allow-list.
- Split reading from acting: the agent job produces structured output (JSON with a fixed schema); a separate small job validates it and performs the single permitted write (a label, a comment). Never feed raw model output to `run:`, `$GITHUB_ENV`, `$GITHUB_OUTPUT` or a deploy.
- Review every workflow that calls an agent action the way you review a deploy script.

## Reliability and speed

- Build once, deploy that artifact: upload it in the build job, download it in the deploy job, record its digest. Rebuilding in the deploy job can ship different bytes than the tested ones.
- `timeout-minutes` on every job (default is 6 hours of billing). `concurrency` cancels superseded PR runs but never a deploy.
- Cache dependencies by lockfile hash (`setup-node` `cache: npm`). Run independent jobs (lint, unit, typecheck) in parallel and shard slow suites; fast feedback keeps people from skipping checks.
- **Required checks and path filters.** A workflow skipped by a path filter leaves a required check pending forever. Use one always-running aggregate job (`if: always()`) that fails unless every `needs.*.result` is `success`, and make that the required check. `skipped` and `cancelled` are not success unless policy says so.
- A workflow file in a PR runs the PR's version of it; changes to `.github/workflows/` and CODEOWNERS deserve owner review.
- Lint workflows with `actionlint`, and `zizmor` for security findings, when installed.

## Fixing a red build

Find the failing check for this head commit (`gh pr checks`, `gh run list --branch <b>`, `gh run view <id> --log-failed`). Read the first failure, not the cascade. Classify: a real regression in your change (fix the code), a wrong or outdated test (fix it and say why), flaky (one rerun; if it passes, record the flake and fix its cause rather than rerunning forever), infrastructure or an outage (report; rerun later), an external check outside GitHub Actions (report its URL, do not guess). Do not retrigger CI with empty commits or by weakening a gate. Pending is not passing: wait on state change, not on repeated log reads. After review comments, answer each one and mark what changed; a new push does not resolve a concern by itself.
