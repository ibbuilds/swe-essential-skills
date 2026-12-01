# Supply chain: audits, lockfiles, scripts, updates

Most malicious releases are found and pulled within hours, and most advisories in a lockfile do not touch your code. Both facts shape the defaults below: wait before adopting a brand-new release, and triage findings by reachability instead of by count.

## Vulnerability triage

Scan the lockfile, not the manifest: `npm audit --omit=dev --audit-level=high`, `pip-audit`, `cargo audit`, `govulncheck ./...` (Go also checks whether your code calls the vulnerable function), or `osv-scanner` across ecosystems (`--help` for your version's syntax). For each finding, answer in order:

1. **Which package, which path?** `npm ls <pkg>` shows the chain; a transitive package is fixed through its parent.
2. **Does it ship?** Runtime dependency, dev tool, or build step. A build or CI tool can still compromise artifacts, so "dev only" lowers the priority without clearing it.
3. **Is it reachable?** Read the advisory's affected function and its preconditions. ReDoS needs attacker-controlled input to the vulnerable regex; prototype pollution needs untrusted objects merged; a CLI-only flaw does not matter to a server. Record the evidence for reachable or not.
4. **How urgent?** Context-adjust the CVSS: exploited in the wild (CISA KEV) or a high EPSS score goes first; an unreachable high goes after a reachable medium.
5. **Fix, smallest first.** A patched version inside the current range (`npm audit fix`, never `--force`, which takes unreviewed major bumps) → upgrade the parent → replace the dependency → remove it → `overrides` or a pin with an owner, a reason and a review date. Accepting a risk needs the same owner, reason and date.
6. **Verify the resolved version.** `npm ls <pkg>` must show the patched one in the lockfile and in the built artifact, then run the tests.

Never suppress a finding to turn CI green without that record.

<audit-triage>
| Finding | Path | Ships? | Reachable (evidence) | Action | Owner / review date |
| --- | --- | --- | --- | --- | --- |
</audit-triage>

## Lockfiles

- Commit the lockfile. CI installs with `npm ci`, `pnpm install --frozen-lockfile`, `yarn --immutable`, `uv sync --locked`, `cargo build --locked`, so what was reviewed is what ships.
- Never delete and regenerate a lockfile to fix a conflict: it silently upgrades every transitive package at once. Merge it, or reinstall from the merged manifest.
- Use the repo's package manager and its pinned version (`packageManager` field). A second lockfile next to the first is a bug.
- Review a lockfile diff like code:
  - the count of added packages is proportional to what you added (one new package pulling 40 more is a decision);
  - `resolved` URLs all point at the registry or your mirror; `git+`, `http:`, tarball and `file:` sources need a reason;
  - `integrity` changing for an unchanged version means a republished tarball: stop;
  - new `hasInstallScript: true` entries (`grep -c hasInstallScript package-lock.json` before and after);
  - alias names (`npm:other@1`) and names one character from a well-known package;
  - unrelated churn from a different npm version: drop it from the commit.

## Install scripts and release age

- npm runs dependencies' install scripts by default. Run installs with `--ignore-scripts` (or `ignore-scripts=true` in `.npmrc`) and rebuild only the packages that need it (`npm rebuild <pkg>`). pnpm 10+ blocks them unless allowed (`allowBuilds`, named `onlyBuiltDependencies` before pnpm 11). In Python prefer wheels (`--only-binary=:all:`), since source builds run `setup.py`.
- Gate fresh releases. npm: `min-release-age=<days>` in `.npmrc` (npm 11); pnpm 11: `minimumReleaseAge` defaults to 1 day; Renovate: `minimumReleaseAge`; Dependabot: `cooldown` (default 3 days for version updates, never delaying security updates). Seven days for a production app is a reasonable start; exempt your own packages and urgent security fixes by name.
- Verify what you pull: `npm audit signatures` checks registry signatures and provenance attestations; trusted publishing (OIDC from CI) beats long-lived publish tokens for packages you release.
- Dependency confusion: scope internal packages (`@corp/x`) and map the scope to your registry in `.npmrc`, so a public package of the same name never wins.

## Pinning

- Applications: the lockfile is the pin; the manifest may keep ranges. Exact versions in the manifest make updates visible in review and suit Renovate.
- Libraries: ranges in `dependencies` (consumers must dedupe); dev tooling pinned through the lockfile.
- GitHub Actions: pin third-party actions to a full commit SHA, since tags can be re-pointed (the March 2025 `tj-actions/changed-files` compromise did exactly that). Pin container base images by digest.

## Automated updates

- Group so one PR replaces twenty: one weekly group for minor and patch updates (dev dependencies in their own), related packages together (a framework and its plugins), each major on its own PR with the upgrade guide linked.
- Never auto-merge a major. Auto-merge patch updates of dev tooling only when CI covers the repo.
- Renovate: `config:recommended`, `packageRules` with `matchUpdateTypes` and `groupName`, `minimumReleaseAge`, and `schedule`. Dependabot: `groups` with `update-types`, `cooldown`, `open-pull-requests-limit`.
- Treat the bot's PR as an upgrade: [UPGRADE.md](UPGRADE.md) applies when it is a major.

## Removing unused dependencies

Candidates: `knip` or `depcheck` (JS and TS), `deptry` (Python), `cargo machete`, `go mod tidy`. Before deleting, grep for what static analysis misses: plugins loaded by name from config (ESLint, Babel, PostCSS, Jest transformers), binaries called from `package.json` scripts and CI files, peer requirements, `@types/*` that go with the removed package. Remove in its own commit, then build, test and lint. Done when the install is smaller and nothing referenced the package by name.
