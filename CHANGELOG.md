# Changelog

## Unreleased (0.9.0)

No release has been cut yet. The first release will be 1.0.0, once the pack has been tested in real projects.

Rebuilt the pack around the whole engineering lifecycle after reviewing `main`, PRs #52 and #53, the legacy suite at `35cc01c` and the reference packs in [docs/REFERENCES.md](docs/REFERENCES.md). There are fifteen skills, and each is kept only where an eval shows it beats Claude Code with its built-in skills and no plugin.

### Skills
- **New:** `architecture` (replaces `decide`), `foundations`, `backend`, `database`, `frontend`, `security` (builds secure code; diff review stays with `/security-review`), `operations` (replaces `incident` and adds observability and SLO alerts).
- **Renamed:** `debug` to `diagnose` (Claude Code ships `/debug`), `tdd` to `testing` (test-first plus suite quality and flaky or slow suites), `perf` to `performance`, `slices` to `tickets`.
- **Merged:** `verify-ui` into `done`, which calls the built-in `run` skill for UI checks.
- **Reworked:** `tickets`, `refactor`, `ship`, `llm-feature` and `done`, each around the failures their shell trials expose rather than a fixed procedure.
- **Removed:** `deps` (with `upgrade` merged into it) and `spec`. Opus and Haiku passed every one of their shell trials as often without the skill as with it, so their seven cases stay as `baseline-only` evidence.
- **Not built:** scope discipline, reusing helpers and merge conflicts. Claude scored 1.00 on each without a skill, so those cases stay as `baseline-only` evidence.
- **Fixed from failed runs:** `deps` stopped to ask when a requested package did not exist (before its removal); `frontend` now dedupes only successful or in-flight inputs and announces errors after a failed submit; `operations` stops a service under test by its PID, after two runs killed every Node process on the machine with `taskkill /IM node.exe`.

### Activation
- The SessionStart hint now names the area skills. Before, Claude never loaded `frontend` while building a form (0 of 3 runs).
- `architecture` also fires on design-doc requests.

### Evals
- Shell trials (`evals-shell/`, `npm run trial`) give Claude a real repository and run hidden tests against the result. Every case keeps a naive and a sound reference solution, and `npm run check:refs` proves the check fails the first and passes the second.
- Trials run each arm with a clean config (`--clean-home`), spread usage across the 5-hour window, and drop runs the harness decided (rate limits, refused tools, no model call) instead of scoring them zero.
- Graders fixed after reading failed runs where the grader, not the code, was wrong: `llm-feature-behavior-1` failed a sound retry and an eval runner not named `eval`; `architecture-behavior-1` failed a revisit section and a doc that named both causes of the slowness; `tickets-behavior-1` and `-2` read ownership from any mention instead of a ticket's declared coverage; `refactor-behavior-1` and `diagnose-behavior-2` had a broken reference and a fact the repo never stated; `architecture-behavior-1` missed yearly order volume as grounding; `testing-behavior-2` judged the trace, so a mutation check that edits and restores the source failed it, and now checks the final workspace.
- `npm run eval:summary` keeps the latest result per arm, so re-running one arm no longer hides the other, and leaves out runs that hit the usage limit (read from the trace for older results) in shell trials and plugin evals alike.
- Shell trials stream each run's trace to disk, survive a temp folder still locked by a leftover process, and give trials started in the same second their own results folder.
- Trigger cases run against a clean worktree when `tmp/` holds more files than `claude plugin eval` will scan.

### Results
- Opus: twelve of the fifteen skills beat the no-plugin baseline on their behavior cases, by +21 pp (`testing`) to +100 pp (`foundations`); `backend` and `database` tie on Opus and gain +22 pp on Haiku. `frontend` ties on Opus (5/9 vs 5/9) and its Haiku run did not finish, so it ships as unproven.
- Triggers: 80 of 90 cases correct in all 3 runs (259 of 270 runs).
- Per-skill table in the README; per-case numbers in [evals/RESULTS.md](evals/RESULTS.md).

## Earlier work

- The first plugin version (twelve skills, eval cases, a lint script and CI) was tagged 1.0.0 before it was ready; that tag and release were withdrawn. The legacy suite before the plugin remains in the history at commit `35cc01c`.
