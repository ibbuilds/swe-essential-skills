---
name: done
description: 'Final check before reporting back on any task that changed code or config. Use when finishing every such task, before your last message says done, fixed, works, passing or "should work now", before committing or opening a PR, after a subagent or another agent reports success, and when asked to check a change ("make sure it works", "does it look right", "verify it"), or "tell me when it''s done", even when the change is one line or the checks were green earlier in the session.'
metadata:
  type: technique
---

**Done** means each claim in your last message has evidence from this exact state of the code, that matches what the claim says, and the bar was not lowered to get it.

1. **Check the goal, not the diff.** Write the user's request as checkable outcomes (from the request, spec, issue or commit message), then verify each one against the running code: it exists, it does the real work (not a stub or hard-coded value), it is reachable from a real entry point, and real input reaches real output. Tests written by the author of the change prove what the author thought of. Add the case they did not: the largest input, empty, special characters, the second page, a failure. Depth: [EVIDENCE.md](EVIDENCE.md).
2. **Match evidence to claim.** Run every gate the repo has (tests, typecheck, lint, build) after the last edit, read the counts (passed, failed, skipped), and quote them. A test command that skips the changed code's tests: fix it.

| Claim | Needs | Does not show it |
| --- | --- | --- |
| Tests pass | Whole-suite output from after the last edit | An earlier run, one file, one package |
| Bug fixed | The reproduction red before, green after | The suite passing |
| Feature works | Each acceptance item exercised, including an edge | The build succeeding, the author's own tests |
| UI works | The page in a running current build, console and network ([UI.md](UI.md)) | The component compiling |
| Behavior change is complete | Callers, docs, help text, examples and the changelog updated | The code and its tests |
| Someone else's work is good | The diff read and the gates run by you | Their report, their green run |

3. **Scan the diff for a lowered bar.** Any of these turns "green" into "not verified" until the user agrees: skipped, focused or deleted tests; assertions loosened to match output; suppressions (`@ts-ignore`, `eslint-disable`, `noqa`, `any` casts); lowered coverage, lint or perf thresholds or raised timeouts; swallowed errors or empty catches; stubs, `TODO`s and hard-coded returns; fallbacks nobody asked for; a subset run; bypassed hooks (`--no-verify`). A red check is fixed at its cause. Changing the expectation is right only when the intended behavior changed, and the report says so.
4. **Follow the change outward.** Search for everything that names what you changed: other callers and tests in other folders, docs, README, `--help`, examples, completions, config, CI. A user-visible or breaking change goes in the changelog's Unreleased section when the repo keeps one.
5. **Say what you did not verify.** "Not verified: <why>", plus the exact command or steps for the user. Without a shell, every result is "not run".

<done-report>
**Claim:** <what is done>
**Evidence:**
| Check | Command or steps | Result (quoted) |
| --- | --- | --- |
**Bar:** unchanged, or <pattern at file:line and why>
**Not verified / for you to check:** <steps, or nothing>
</done-report>
