# CI and branch protection

## Workflow rules (GitHub Actions)

- **Same commands as local.** CI runs the scripts from the manifest, so a green local run predicts a green CI run. One job is enough for a small project; split into parallel jobs only when the run exceeds a few minutes.
- **Triggers:** `pull_request` and `push` to the default branch. Do not use `pull_request_target` for checks that run contributor code; it runs with the base repository's secrets and write token.
- **Least privilege:** top-level `permissions: contents: read`, and widen per job only for a job that needs it (a release job needing `contents: write`, a deploy job needing `id-token: write`). The default token is otherwise broader than a test job needs.
- **Pin actions:** pin third-party actions to a full commit SHA with the tag in a comment, because tags can be moved; GitHub-owned actions (`actions/*`) pinned to a major tag are an accepted compromise. Resolve the current version instead of recalling it: `gh api repos/actions/checkout/releases/latest --jq .tag_name`, and the SHA with `gh api repos/<owner>/<repo>/commits/<tag> --jq .sha`. Never use `@main`, `@master` or `@latest`.
- **Install from the lockfile:** `npm ci`, `pnpm install --frozen-lockfile`, `yarn install --immutable`, `uv sync --locked`, `cargo test --locked`. A plain `npm install` in CI can drift from what developers tested.
- **Cache through the setup action:** `actions/setup-node` with `cache: npm` (needs a committed lockfile), `setup-python` with `cache: pip` or `astral-sh/setup-uv` caching, `setup-go` caches by default. The cache key then follows the lockfile hash.
- **Runtime version from one place:** `node-version-file: .nvmrc` or an explicit version that matches `engines`.
- **Bound the run:** `timeout-minutes: 10` and `concurrency` with `cancel-in-progress: true` for pull requests so pushes do not queue stale runs.
- **No secrets needed for checks.** If a test needs one, it is probably an integration test: run it separately and not on fork pull requests.

## Template (Node)

```yaml
name: CI
on:
  pull_request:
  push:
    branches: [main]
permissions:
  contents: read
concurrency:
  group: ci-${{ github.ref }}
  cancel-in-progress: true
jobs:
  check:
    runs-on: ubuntu-latest
    timeout-minutes: 10
    steps:
      - uses: actions/checkout@<current major>
      - uses: actions/setup-node@<current major>
        with:
          node-version-file: .nvmrc
          cache: npm
      - run: npm ci
      - run: npm test
      - run: npm run typecheck
      - run: npm run lint
```

Replace the `<current major>` placeholders with the versions you resolved. Validate syntax with `actionlint` if it is installed, otherwise re-read the file; you cannot run Actions locally without extra tooling, so say the workflow is unexecuted.

## Branch protection

Settings, Branches (or Rules, Rulesets): protect the default branch; require a pull request before merging; require the status check named after the job (`check` above, spelled exactly as it appears on a pull request); require branches to be up to date if merges are frequent; block force pushes and deletion. Require one approving review once there is more than one maintainer. Branch protection on private repositories needs a paid plan or an organization.

With the GitHub CLI and admin rights:

```sh
gh api -X PUT repos/<owner>/<repo>/branches/main/protection --input - <<'JSON'
{
  "required_status_checks": { "strict": true, "contexts": ["check"] },
  "enforce_admins": false,
  "required_pull_request_reviews": { "required_approving_review_count": 1 },
  "restrictions": null
}
JSON
```

Apply it only when the user asks; it changes who can merge.

## Other supply-chain basics (OpenSSF Scorecard concepts)

Pinned dependencies, token permissions, branch protection and a security policy are what Scorecard scores. Dependabot or Renovate for updates and a `SECURITY.md` are worth one line of suggestion, not unrequested files.
