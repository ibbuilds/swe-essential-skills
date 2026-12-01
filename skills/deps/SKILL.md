---
name: deps
description: 'Dependency choices and changes checked against the registry, not memory. Use when the user says "add a library for", "install <package>", "is there a package that", "which library", "upgrade", "bump", "migrate to vN", "npm audit", "Dependabot", "unused packages", or reports deprecation warnings, and before installing any package not in the manifest, even when the name was given, the version seems well known or the upgrade looks like a one-line edit. For framework choices use architecture.'
metadata:
  type: technique
---

**Dependency work** treats every package name, version and API as unverified until the registry or official docs confirm it. A dependency is code you did not write, running with your permissions, so each one has to earn its place.

## Adding

1. **Do you need it?** Look in this order: the platform and standard library (what Node 22+, Python and browsers already do is in [CHOOSE.md](CHOOSE.md)), a dependency already installed, about 50 lines of your own code, then a package. Stop hand-rolling at security-sensitive or easy-to-get-wrong work (crypto, HTML sanitizing, auth protocols, time zones, parsers for untrusted formats) and use a vetted package. Done when you can name what you ruled out.
2. **Verify the name.** Models invent package names, and attackers register them. USENIX Security 2025 measured at least 5.2% invented names from commercial models and 21.7% from open-source ones, and 43% of invented names recurred in all ten reruns. A name that resolves proves nothing: typos resolve to registry "security holding packages" (`crossenv` for `cross-env`), and a squatter's package resolves too. Query the registry (`npm view <name> time.created dist-tags repository.url deprecated scripts`, `pip index versions`, the PyPI JSON API) and confirm the spelling against the project's own docs, a first publish well before today, a repository whose README names this package, maintainers, downloads, license and install scripts. Done when each is read from the registry; a field you could not get is "unknown", never "fine". When a requested name does not exist, never install a lookalike; say so, then finish the job with step 1's next option (usually your own code) instead of stopping to ask.
3. **Choose between candidates** with the criteria and thresholds in [CHOOSE.md](CHOOSE.md): maintenance, bus factor, license, transitive weight, native builds, module format.
4. **Install with the repo's package manager** (the lockfile names it), in the right workspace and section (runtime or dev), so manifest and lockfile change together. Never clear an install error with `--force`, `--legacy-peer-deps`, `overrides` or by deleting the lockfile: a peer conflict usually means a companion package must move too. Done when `npm ls` (or the tool's equivalent) reports no invalid or missing packages.
5. **Code against the installed version's docs or types**, not memory. Done when every call you wrote exists in that version.

## Changing

- **Upgrades**, including "latest", "migrate to vN", end-of-life runtimes and deprecation warnings: follow [UPGRADE.md](UPGRADE.md).
- **Audit findings, lockfile diffs, install scripts, pinning, Renovate or Dependabot, removing unused packages**: follow [SUPPLY-CHAIN.md](SUPPLY-CHAIN.md).

<dependency-note>
**Added:** <name>@<version> (<license>, <size>, last release <date>, <downloads>)
**Why:** <the job, and what was ruled out: standard library, existing dependency, own code>
**Checked:** <commands or URLs, and what is still unknown>
</dependency-note>

When no network or registry tool is available, say so, mark every name and version "unverified", and give the commands that confirm them.
