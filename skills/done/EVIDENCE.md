# Evidence that matches the claim

## Goal-backward verification

Start from what the user should be able to do after your change, then ask what must be true for that. Check each in order and stop at the first failure:

1. **Exists:** the file, function, route or flag is there.
2. **Substantive:** it does real work. A function that returns a constant, ignores its arguments, logs "TODO" or catches and drops the error satisfies "exists" and nothing else.
3. **Wired:** it is reachable from the real entry point (router, CLI parser, scheduler, event dispatcher, export in the public index). Code that is correct but never called is not delivered.
4. **Data flows:** real input reaches real output. Run it end to end with realistic data and compare the output to what the user would expect, not to what the code returns. Look at the result, not the exit code.

Tests green but goal missed is the common failure: the tests came from the same understanding as the code. Compensate by choosing inputs the author did not: the limit (page two, the 101st row, the 10 MB file), empty and single-element, awkward characters (commas, quotes, newlines, accents, emoji), boundaries on each side, concurrency, a failing dependency, and the previous behavior that should still work.

## Gates

- Find them in package scripts, Makefile, CI config and README. Run the same commands CI runs, in the same order. A subset (one file, one package of a monorepo, `-k name`) is a subset, and the report says so.
- Read the summary, not just the exit code: failed, skipped and todo counts, and the number of tests run. A suite that ran 0 tests passes.
- Re-run after the last edit, including edits made to fix the previous failure. Output from before that edit describes a different program.
- Flaky results: run the failing check several times and report the rate. A pass after a retry is "flaky", not "passing".
- Build artifacts and servers may be stale. A running dev or preview server can serve an old bundle; restart or rebuild before looking at it, and say which build you looked at.

## Lowered-bar scan

Run `git diff` over everything the task changed, tests and config included, and read it for these:

- `.skip`, `.only`, `xit`, `xdescribe`, `@pytest.mark.skip`, `t.Skip`, `todo`, deleted test files, deleted assertions, `expect.anything()` or `toBeTruthy` replacing a value.
- Expected values edited to match new output without a stated behavior reason. Updating a test is correct when the requirement changed (say so); it is a lowered bar when the code was wrong.
- Suppressions and casts: `@ts-ignore`, `@ts-expect-error`, `# type: ignore`, `eslint-disable`, `noqa`, `as any`, `unsafe`.
- Snapshots and golden files rewritten by an update flag (`-u`, `--update-snapshots`, `--test-update-snapshots`, `UPDATE_GOLDEN=1`): read every changed line; each must follow from the requested behavior change.
- Thresholds: coverage floor, lint rule off, performance budget raised, timeout or retry count increased, `continue-on-error`, CI job removed.
- Swallowed failures: empty `catch`, `|| true`, `2>/dev/null` on a check, a fallback returning a default or mock data where the real path failed.
- Hooks bypassed: `--no-verify`, disabled pre-commit.

Quote what you found and why, or say none. If the user asked for the bar change, record it as theirs.

## Independent check of someone else's report

A subagent's or another agent's "done, tests pass" is a claim. Read the diff (`git diff`, `git log -p` for their commits), run the gates yourself, then run the acceptance items the original request implied, with a case their tests did not cover. Treat what they say they ran as a lead for what to run. If the diff touches more than was asked, say so.

## What changes alongside the code

Search for the old name, flag, route, message, default or format everywhere: callers, tests in other folders, README and docs, help text, examples and scripts, shell completions, config, Dockerfiles and CI files, error messages, and translations. Update or list each hit. A user-visible or breaking change belongs in the changelog's Unreleased section (or the repo's equivalent), with the migration step when users must do something. Do not invent a changelog the repo does not keep.

## Wording

Say exactly what was observed: "`npm test`: 41 passed, 0 failed, 0 skipped (run after the last edit)". Avoid "should work", "looks good", "all green" without a command. When something could not be run: "Not verified: needs a browser; open http://localhost:5173/settings, click Save, expect the button to read 'Saving…' and one PUT /api/profile in the Network tab."
