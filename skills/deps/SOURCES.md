# Sources for `deps`

Everything is rewritten in this repository's own words. No text was copied.

| Source | License | Used for |
| --- | --- | --- |
| Spracklen et al., "We Have a Package for You!", USENIX Security 2025 (usenix.org/conference/usenixsecurity25/presentation/spracklen) | Open access paper | Package-hallucination rates (5.2% commercial, 21.7% open-source, 43% repeated in all ten reruns); the point that a resolving name proves nothing |
| npm docs: `config` (`min-release-age`, `ignore-scripts`), `npm audit`, `npm audit signatures`, `npm ls` (docs.npmjs.com) | Artistic-2.0 (npm CLI docs) | Release-age gating, audit and signature commands, lifecycle scripts |
| pnpm docs and 10.x / 11.0 release notes: `minimumReleaseAge`, `allowBuilds` / `onlyBuiltDependencies`, `blockExoticSubdeps` (pnpm.io) | MIT | Script blocking and release-age defaults |
| GitHub docs: Dependabot options reference, `cooldown`, and the July 2026 default-cooldown changelog | GitHub docs terms | Cooldown semantics, security updates exempt |
| Renovate docs: Minimum Release Age (docs.renovatebot.com) | AGPL-3.0 (docs concepts only) | Release-age behavior per package manager; grouping rules by concept |
| Seth Larson (PSF) coined "slopsquatting"; Cloud Security Alliance research note, 2026-04 | Concept only | Terminology |
| Legacy suite of this repo: `git show 35cc01c:skills/swe-essential-skills-software-security/references/response-and-dependencies.md` and `swe-essential-skills-software-evolution/references/upgrades-and-compatibility.md` | MIT (this repo) | Reachability-first triage, regenerate-and-inspect lockfile practice, compatibility surfaces, suppressions with owner and review trigger |
| Prior `deps` skill in this repo (registry-over-memory, one major at a time) | MIT (this repo) | Kept: registry verification and stepwise upgrades (baseline 0/3 stepwise on Next 12 to 15) |
| Registry observations made while building the eval cases (`npm view crossenv`: security holding package; `@asteasolutions/zod-to-openapi` 7.x peers `zod ^3`, 8.x and 9.x peer `zod ^4`) | n/a | Case design and examples |
| CISA Known Exploited Vulnerabilities, FIRST EPSS | Public | Concepts only: ranking by exploitation evidence |
| OpenSSF Scorecard, `osv-scanner`, `pip-audit`, `govulncheck`, `knip`, `deptry` | Apache-2.0 / MIT | Tool names and what each checks |

Not used: CC-BY-SA material (for example Trail of Bits skills), HashiCorp (MPL) content, unlicensed repositories.
