# Flaky tests

A flaky test passes and fails on the same code. Each retry or longer sleep hides a real race, a clock assumption or shared state, and the suite stops being trusted. Find the cause and remove it.

## 1. Reproduce before touching anything

- Loop the one test: 50 to 200 runs (`for i in $(seq 100); do npx vitest run file -t name || break; done`, `pytest --count 100` with pytest-repeat, `go test -count=200 -run Name`).
- Stress the machine: run it while other CPU-bound work runs, or limit it to one core. Timing flakes appear under load.
- Shuffle order and isolate: run the file alone, then the full suite, then in random order (`pytest -p randomly`, `jest --randomize`, `go test -shuffle=on`). A test that fails only in the full suite shares state.
- Run in parallel with the suite's own parallelism. Shared files, ports and database rows collide only then.
- Keep the failing output and the seed.

Done when the failure reproduces on demand, or you can say why it does not.

## 2. Classify the cause

| Cause | Signature | Fix at the cause |
| --- | --- | --- |
| Real time | Fails under load; `sleep(100)` then an assertion; "expires after N ms"; fails near midnight or month end | Control the clock: inject a clock into the code, or use fake timers (`jest.useFakeTimers`, `vi.useFakeTimers`, node:test `mock.timers`, `freezegun`, `time-machine`). Advance time explicitly |
| Waiting for async work | Fixed sleep before checking a result | Wait for the condition with a deadline (poll the state, await the promise, `waitFor`, an event), not for a duration |
| Shared state | Fails only after another test, or in a different order | Give each test its own state: fresh instance, temp directory, own database schema or a transaction rolled back after the test. Reset module singletons and caches in setup |
| Concurrency | Result depends on which task wins | Make the order deterministic with a latch, barrier or controllable fake; assert the invariant (exactly one winner), not who wins |
| Randomness | Different data each run | Seed it, or print the seed and generate within the contract |
| Environment | Passes locally, fails in CI | Locale, timezone, file ordering from the file system, port in use, missing network, case-sensitive paths. Pin or remove the dependency |
| External service | Network or third-party errors | Replace at the process boundary with a fake; keep one contract test against the real service outside the main suite |
| Unordered output | Map or set iteration, query without ORDER BY | Sort in the test or make the code deterministic |

## 3. What is not a fix

- Longer sleeps, wider timing margins, higher timeouts.
- Retrying the test, or the CI job, until green. A retry that passes records a defect as success.
- Skipping or deleting the test. Quarantine is acceptable only with an owner and a date, and the user decides.
- Asserting less. After the fix the test must still fail when the code is wrong: break the code in a scratch copy and watch it fail.

## 4. Prove the fix

- Run the repaired test 50 to 200 times, in the shuffled and the stressed setup that reproduced the failure.
- Check that the test no longer waits on real time: its duration should drop to milliseconds.
- State the cause in the commit message so the next reader recognizes the pattern.

## Hanging and slow tests

Give every wait a deadline so a hang fails with a message instead of stalling CI. Find leaked handles (open servers, intervals not cleared, un-closed connections) that keep the runner alive, and close them in teardown.
