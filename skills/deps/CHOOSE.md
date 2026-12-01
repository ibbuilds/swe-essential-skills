# Choosing a dependency, or none

## First, the platform

Check the runtime before the registry. Each of these replaced a popular package; confirm the stability and minimum version in the runtime's docs for the version this repo targets.

| Job | Built in |
| --- | --- |
| HTTP calls, timeouts, cancellation | `fetch`, `AbortSignal.timeout()` (Node 18+, browsers) |
| IDs, hashing, passwords, random | `crypto.randomUUID()`, `node:crypto` (`createHash`, `scrypt`, `randomBytes`), `crypto.subtle` |
| `.env` files | `--env-file`, `process.loadEnvFile()`, `util.parseEnv()` |
| CLI flags, colors | `util.parseArgs`, `util.styleText` |
| Deep copy, grouping, sorting copies | `structuredClone`, `Object.groupBy`, `toSorted` |
| Dates, relative times, plurals, lists | `Intl.DateTimeFormat`, `Intl.RelativeTimeFormat`, `Intl.PluralRules`, `Intl.ListFormat` |
| Tests, watch mode, globbing, SQLite | `node:test`, `node --watch`, `fs.glob`, `node:sqlite` (check the stability index) |
| Retry, sleep, concurrency limits | `timers/promises`, a 15-line loop, `Promise.allSettled` |
| Python | `tomllib`, `zoneinfo`, `pathlib`, `secrets`, `argparse`, `asyncio.TaskGroup` and `asyncio.timeout`, `itertools.batched`, `dataclasses` |

Then an existing dependency (read the manifest and `npm ls --depth=0`; two date libraries is a bug). Then your own code: a small, stable job of up to about 50 lines (a duration parser, a retry loop, a rate limiter, a `slugify`) costs less than a package's lifetime of updates, audits and install scripts. Keep a package where correctness is hard or security depends on it: crypto primitives, HTML or Markdown sanitizing, JWT and OAuth, time-zone arithmetic, parsers for untrusted binary or markup formats, validation libraries your whole app speaks.

## Comparing candidates

Read these from the registry and the repository, then write a three-line comparison that includes the "no dependency" option.

| Signal | Good | Worry |
| --- | --- | --- |
| Maintenance | Release or substantive commit within 12 months (domains with security fixes: 6); issues answered | `npm view <pkg> deprecated` set, archived repo, a README that points to a successor |
| Bus factor | An organization or 2+ maintainers with publish rights | One maintainer on something critical. Know your exit: vendoring or a fork |
| License | MIT, BSD, Apache-2.0, ISC (`npm view <pkg> license`) | GPL or AGPL in code you ship or serve, source-available terms (SSPL, BUSL, Elastic), no license at all (all rights reserved). Check the transitive licenses too, and whether a recent release changed the license |
| Transitive weight | Zero or few dependencies (`npm view <pkg> dependencies`, `npm install --dry-run`) | Dozens of packages for a small job: each one is another maintainer, another install script, another advisory feed |
| Install scripts and native builds | None, or prebuilt binaries for your Node, OS, CPU and libc (Alpine is musl) | `node-gyp` at install, `postinstall` that downloads or runs code, no prebuild for your target. Node-API addons are ABI-stable across Node versions |
| Module format | `exports` map, ESM and CJS builds, bundled types | ESM-only into an old CJS toolchain (Node 22.12+ can `require()` ESM), missing or hand-maintained types, deep imports into internals |
| Size (front end) | Tree-shakeable, `sideEffects: false`, small gzip size (bundlephobia, `size-limit`) | Tens of KB for a 2 KB job; a whole utility library imported for one function |
| Provenance | npm provenance attestation, trusted publishing, a clean `npm audit signatures`, OpenSSF Scorecard | Publishes from a personal laptop, no tags matching releases |
| Fit | The framework's own docs recommend it; API fits the job without a wrapper | A 3-year-old tutorial is the only recommendation |

Popularity is a tie-breaker, not a signal: compare downloads against the alternatives, and read the dependents list. A package copied by AI suggestions can be popular and abandoned.

## Other ecosystems

- Python: PyPI JSON (`https://pypi.org/pypi/<name>/json`) gives upload times, yanked releases and `requires_python`; prefer packages that ship wheels for your platform (`pip download --only-binary=:all: --no-deps`); a compiled-only package needs a toolchain in CI and in the image.
- Go: `go list -m -u all`, `go mod why <module>`, pkg.go.dev imports count; the standard library covers HTTP servers, JSON, and structured logging (`log/slog`).
- Rust: `cargo tree -d` for duplicate versions, `cargo deny` for licenses and advisories, crates.io recent downloads.

## Recording the choice

<dependency-choice>
**Job:** <what it must do>
**Options:** <no dependency | pkg A | pkg B>, each with the signals that decided it
**Pick:** <choice> because <reason>. Exit plan: <how to replace it>
</dependency-choice>
