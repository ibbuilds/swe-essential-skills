---
name: testing
description: 'Tests that catch real bugs: building test-first, adding tests, choosing the level, fixing flaky or slow suites. Use when the user says "TDD", "test-first", "add tests", "write tests for", "coverage", "flaky test", "tests are slow", "should I mock this", "property-based", or asks for a new function, class, endpoint or option in a repo with tests, even when the change looks like three lines and tests-after seems faster. For a bug report use diagnose; for CI pipelines use ship.'
metadata:
  type: technique
---

**Testing** makes the suite fail when the code is wrong, and only then. A test earns its place by naming the bug it catches.

## New behavior: test first

Test-first is the default; follow the user if they choose otherwise. A test written after the code passes on its first run, so you never learn whether it can fail.

1. List the behaviors, simplest first, each as input to expected result. Include boundaries and error paths.
2. One behavior per cycle: write one test, run it, and check that it fails because the behavior is missing (not an import or syntax error). Write the least code that passes it, run the whole suite, and only then write the next test. A batch of tests written up front checks imagined behavior, and one run cannot show which behavior each line of code is for. Done when the list is empty and the suite is green.

Without a shell, mark red and green "not run" with the suite command.

## Tests for existing code

Pin what the code does, then compare it with its comments and docs. Report disagreements to the user instead of choosing silently. Never edit the source to fit a test unless asked.

## Make tests able to fail

- Expected values are literals worked out by hand, never computed with the code's own logic.
- Cover each boundary on both sides (0, 1, max, max+1, empty, single element), each validation branch and each error path. Assert the error type and message, not only that something threw.
- A rejection test must fail when the call succeeds: `assert.rejects`, `expect(...).rejects`, `pytest.raises`, or a returned promise. Never an assertion inside a bare `catch`, and never an un-awaited async assertion.
- Assert observable behavior through the public interface. Asserting private calls or constants makes a change detector.
- Check strength by breaking the code on purpose in a scratch copy (flip a `<`, drop a branch, return early). If the suite stays green, the test is missing. Restore the code.

## Choose how to test

- Many inputs share one rule, or the code is a parser, serializer, encoder, merge or allocator: read [PROPERTIES.md](PROPERTIES.md). Example tests alone leave mutants alive here.
- Level, test doubles, contract tests, fixtures, suite speed: read [LEVELS.md](LEVELS.md). Short form: the lowest level that can fail for the real cause; double only what crosses a process boundary (network, clock, randomness, paid APIs); build fixtures through real constructors.
- A test that passes or fails without a code change: read [FLAKY.md](FLAKY.md). Find the cause. Longer sleeps, wider margins, retries and skips are not fixes.

## Report

<testing-report>
**Tests:** <N added, behaviors covered, levels used>
**Seen failing:** <failure line for each new test, or "not run">
**Suite:** `<command>`: <passed/failed>. Pre-existing failures: <names or none>.
**Strength check:** <deliberate break and which test caught it, or "not run">
</testing-report>

## Excuses

| Excuse | Reality |
| --- | --- |
| "Three lines, I'll test after." | It passes on the first run. You have not seen it fail. |
| "Tests first, then all the code." | Imagined behavior. One test, then its code. |
