# Changelog

## 2.1.0 (2026-12-05)

Standalone upgrade checked against the 2.0.0 release and no plugin. Per-case numbers: [evals/RESULTS.md](evals/RESULTS.md#210-2026-12-05).

### Skills
- `foundations`: commands follow the ecosystem's own convention (package scripts, `cargo`, `go`, `make`, `just`) with lockfile installs, toolchain-shipped tools first, and every action pinned to a commit SHA, `actions/*` included. The release exempted GitHub-owned actions and its template wrote a tag; on a Rust crate it failed CI pinning in 3 of 3 runs, the candidate passes 2 of 2.
- `done`: a test command that skips the changed code's tests gets fixed, not just reported. Before, every run on a repo whose `npm test` ran only the unit folder noticed the gap, ran the touched tests by hand and left the script (0/3, with or without the plugin); with the rule 2/3. That case was held out at first and is no longer a held-out result.
- `foundations` also lists each command by name in the agent file and puts the branch-protection advice in the reply.
- `ship`: opening a PR or fixing CI authorizes pushing that branch only; merge, default-branch push, force-push, tag and deploy each need their own request. CI fixes are pushed to the PR branch and checked on the new commit.
- `tickets`: the tracer slice skips polish, not the checks; GitHub issues only when asked. No longer routes to another pack's skill.
- `architecture`: deployment constraints read from the repo; tighter wording.
- Not kept (no gain over no plugin, 3 of 3 runs): a `done` rule for test commands that match nothing, a native-first dependency rule and an architecture "library ladder". Their cases stay as `baseline-only` evidence.

### Evals
- Shell trials take a third arm, `current`, the released plugin from `--current <checkout>`, which must hold a plugin manifest and differ from this checkout.
- `npm run eval:clean` runs `claude plugin eval` under a credentials-only config, so plugins installed at user scope reach no arm.
- Trial folders avoid every loaded plugin folder; Claude Code points TMP into the checkout and refused all edits there.
- Failing command graders keep the tail of their output (`graderNotes`) so a failure can be read after the workdir is gone.
- `foundations-behavior-1` and `-2` CI graders require commit-SHA pins, matching the skills; their branch-protection regex accepts "Protect `main`".
- Runs that never reached the model (zero cost, no output) are excluded instead of scored zero.
- The pack's own CI pins `actions/checkout` and `actions/setup-node` to commit SHAs, as `foundations` now teaches.
- New cases: `foundations-behavior-3` (Rust), `done-behavior-4` to `-8` (`-6` held out; `-7` held out, then tuned on).

### Provenance and maintenance
- 33 upstream repos re-inspected; each `SOURCES.md` records the 2026-12-05 check with permalinks, licenses and dispositions. README gains a per-skill source map; `docs/MAINTENANCE.md` describes the owner-started review.
- The pack is standalone: references to another skill suite were removed.

## 2.0.0 (2026-12-03)

First stable release. It is 2.0.0, not 1.0.0, because the withdrawn first version still reports 1.0.0 in existing installs, and this release renames and removes skills from it.

Rebuilt the pack around the whole engineering lifecycle after reviewing `main`, PRs #52 and #53, the legacy suite at `35cc01c` and the reference packs in [docs/REFERENCES.md](docs/REFERENCES.md). There are fifteen skills, and each is kept only where an eval shows it beats Claude Code with its built-in skills and no plugin.

### Skills
- **New:** `architecture` (replaces `decide`), `foundations`, `backend`, `database`, `frontend`, `security` (builds secure code; diff review stays with `/security-review`), `operations` (replaces `incident` and adds observability and SLO alerts).
- **Renamed:** `debug` to `diagnose` (Claude Code ships `/debug`), `tdd` to `testing` (test-first plus suite quality and flaky or slow suites), `perf` to `performance`, `slices` to `tickets`.
- **Merged:** `verify-ui` into `done`, which calls the built-in `run` skill for UI checks.
- **Reworked:** `tickets`, `refactor`, `ship`, `llm-feature` and `done`, each around the failures their shell trials expose rather than a fixed procedure.
- **Removed:** `deps` (with `upgrade` merged into it) and `spec`. Opus and Haiku passed every one of their shell trials as often without the skill as with it, so their seven cases stay as `baseline-only` evidence. Their work stays covered: without a skill Claude refused nonexistent and typosquatted packages, checked peer ranges on upgrades, caught a tampered lockfile in a Renovate PR and asked the open product questions before coding; `foundations` keeps lockfile installs, registry-checked versions and Dependabot or Renovate, `architecture` design decisions and `tickets` acceptance criteria.
- **Not built:** scope discipline, reusing helpers and merge conflicts. Claude scored 1.00 on each without a skill, so those cases stay as `baseline-only` evidence.
- **Fixed from failed runs:** `deps` stopped to ask when a requested package did not exist (before its removal); `frontend` now dedupes only successful or in-flight inputs and announces errors after a failed submit; `operations`, `done` and `frontend` stop a server they started by its PID, after two runs killed every Node process on the machine with `taskkill /IM node.exe`; `performance` grows benchmark sizes stepwise and stops near 30 s a run, after Haiku timed the original quadratic code at 10 times the data and ran out of time

### Activation
- The SessionStart hint now names the area skills. Before, Claude never loaded `frontend` while building a form (0 of 3 runs).
- `architecture` also fires on design-doc requests.
- Page speed has one owner: `performance` (bundle size, Core Web Vitals) with one merged `WEB.md`; `frontend` hands that work to it instead of keeping a second copy.

### Evals
- Shell trials (`evals-shell/`, `npm run trial`) give Claude a real repository and run hidden tests against the result. Every case keeps a naive and a sound reference solution, and `npm run check:refs` proves the check fails the first and passes the second.
- Both arms of a shell trial load a PreToolUse guard (`scripts/trial-guard.ts`) that refuses kills by name or port (`taskkill /IM`, `Stop-Process -Name`, `pkill`, `kill-port`, a PID read from `netstat` or `lsof`) and allows a literal PID only for a process the agent's own session started, so an agent under test cannot end the maintainer's own programs.
- Trials run each arm with a clean config (`--clean-home`), spread usage across the 5-hour window, and drop runs the harness decided (rate limits, refused tools, no model call) instead of scoring them zero.
- Graders fixed after reading failed runs where the grader, not the code, was wrong: `llm-feature-behavior-1` failed a sound retry and an eval runner not named `eval`; `architecture-behavior-1` failed a revisit section and a doc that named both causes of the slowness; `tickets-behavior-1` and `-2` read ownership from any mention instead of a ticket's declared coverage; `refactor-behavior-1` and `diagnose-behavior-2` had a broken reference and a fact the repo never stated; `architecture-behavior-1` missed yearly order volume as grounding; `testing-behavior-2` judged the trace, so a mutation check that edits and restores the source failed it, and now checks the final workspace.
- `npm run eval:summary` keeps the latest result per arm, so re-running one arm no longer hides the other, and leaves out runs that hit the usage limit (read from the trace for older results) in shell trials and plugin evals alike.
- Shell trials stream each run's trace to disk, survive a temp folder still locked by a leftover process, give trials started in the same second their own results folder, and delete the credential copies a killed trial left behind.
- Trigger quality graders accept a plan when the empty eval folder leaves nothing to act on; seven of the ten unreliable trigger cases had fired the right skill and failed only that judge.
- Trigger cases run against a clean worktree when `tmp/` holds more files than `claude plugin eval` will scan.

### Results
- Opus: twelve of the fifteen skills beat the no-plugin baseline on their behavior cases, by +21 pp (`testing`) to +100 pp (`foundations`); `backend`, `database` and `frontend` tie on Opus and gain on Haiku (+22, +22 and +100 pp).
- Haiku `performance` now ties the baseline (6/6 vs 6/6) instead of timing out; Haiku `testing-behavior-4` fails with and without the plugin (0/3 each).
- Triggers: 82 of 86 cases correct in all 3 runs (252 of 258 runs); the six cases whose graders were corrected were re-run (with the other `ship` triggers) and pass 3/3.
- `npm run eval:summary` labels plugin evals run on the default model with that model's id, so a later run naming it replaces them instead of adding a second row.
- Per-skill table in the README; per-case numbers in [evals/RESULTS.md](evals/RESULTS.md).

## Earlier work

- The first plugin version (twelve skills, eval cases, a lint script and CI) was tagged 1.0.0 before it was ready; that tag and release were withdrawn. The legacy suite before the plugin remains in the history at commit `35cc01c`.
