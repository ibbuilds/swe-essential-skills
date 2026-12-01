# Upgrading a dependency

Upgrade by the vendor's supported path. A guide that says "go through 13 and 14" is a requirement, not a suggestion: codemods and deprecation shims exist only between adjacent majors. Get the project's checks green after every step, and make each step its own commit so a bad one reverts alone.

## 1. Inventory

- Installed version: read it from the lockfile, not from the `^range` in the manifest.
- Target: "latest" means the registry's `dist-tags.latest` today (`npm view <pkg> dist-tags`), not what you remember. Check the target's `engines`, since a new major often raises the minimum Node or Python version.
- Companions that must move with it. Read `peerDependencies` of the target and of every package that depends on it (`npm view <pkg>@<target> peerDependencies`, `npm ls <pkg>`). Typical sets: framework and its runtime (Next.js and React), plugin ecosystems (ESLint and its plugins and parsers), type packages (`@types/*` match the library's major), and add-ons built on the library (a zod schema-to-OpenAPI converter pins the zod major it supports). An add-on that has no release for the new major blocks the upgrade; say so rather than forcing it.
- Runtime support: check the vendor's support table for Node, Python, JDK or the browser baseline. An end-of-life runtime is its own upgrade, done first.

Done when the path is written out (for example 12 → 13 → 14 → 15) with companion bumps per step.

## 2. Read the guide for each step

Open the official upgrade guide and changelog for that exact version through a docs or web tool, not from memory: majors released after your training data exist. Then search the codebase for every breaking change and list the ones that touch it. Use the official codemod when the guide offers one, and review its diff.

Breaking changes that pass a build and fail later (look for them on purpose):

- Changed defaults: timeouts, strictness, trailing-slash or case handling, default exports, cookie flags.
- Stricter validation. A library starts rejecting input it used to accept (RFC-strict UUIDs, URL or email parsing), which fails test fixtures and old stored data.
- Renamed or reshaped results: `.errors` becoming `.issues`, a callback becoming a promise, a field moving into a nested object. Dynamic code returns `undefined` instead of throwing.
- Signature changes where the old call still runs: an argument that became required, a one-argument form that now means something else.
- Module format: ESM-only releases need `import()` or `require(esm)` (supported by default since Node 22.12), and the `exports` map can hide deep imports.
- Peer or transitive packages that now resolve differently.

Done when every breaking change that touches this code is listed for the step.

## 3. Take one step

1. Bump the package and its companions in one install command, so the resolver sees them together.
2. Apply the changes and codemods.
3. Run install, typecheck, build, lint and tests. If the tests do not cover the changed behavior, write a characterization test first for the call sites in the list from step 2.
4. Commit.

Never weaken a test, delete a fixture or loosen a type to get green. If a fixture is invalid under the new rules (a made-up id that no longer validates), fix the fixture and say so. If you cannot run the checks, stop after the first step and hand over the commands.

## Deprecation warnings

Group by emitting package. `npm ls <deprecated-pkg>` shows who pulls it in. Fix the warnings that come from direct dependencies; a transitive one is fixed by upgrading or replacing its parent (`request` brings `uuid@3` and `har-validator`; `rimraf@3` brings `glob@7` and `inflight`). `overrides` for a deprecated transitive package is a last resort with an owner and a review date. Silencing the warning is not a fix.

## When to stop

- The target needs a runtime the deployment does not have: report it and propose the runtime upgrade first.
- A companion has no compatible release: report which one, the issue tracker link, and the options (wait, replace, pin the whole group).
- The change is a security fix only: take the smallest version that contains the fix, not the newest major.

<upgrade-report>
| Step | From → to | Companion bumps | Breaking changes handled (files) | Checks |
| --- | --- | --- | --- | --- |
| 1 | <x → y> | <packages> | <changes> | passed / failed / not run |

Next step: <next version, or done>
Guides read: <URLs>
Not verified: <anything the checks do not cover>
</upgrade-report>
