# Building the red signal

Everything in debugging consumes this signal: bisection, hypothesis tests and probes all need a command that goes red on this bug. With one, the cause is found by elimination. Without one, reading code only produces theories. Spend effort here first.

## The ladder, cheapest rung that reaches the bug

1. A failing test at the seam where the bug occurs. Pick the seam that still contains the real trigger. A single-caller unit test cannot reproduce a bug that needs two overlapping callers, and a test with a stubbed dependency cannot reproduce a bug in that dependency's behavior.
2. A script or `curl` against the running app, printing the symptom.
3. A CLI call on a fixture, diffed against a known-good output.
4. A replayed capture: a saved request, payload, event log or HAR pushed through the code path in isolation.
5. A differential run: the same input through the old and new version, or two configurations, diffing the output. This also feeds `git bisect run`.
6. A throwaway harness: a few lines that call the suspected function with the suspected input.
7. A property or fuzz loop for "sometimes wrong output": 1,000 random inputs, shrink the first failure.
8. A headless browser script when the symptom is in the DOM, console or network.
9. Last resort, a human in the loop: a script that tells the person exactly what to do and records what they report.

Tighten what you have: cut setup and unrelated init, assert the specific symptom ("slug is `creme-brulee`"), not "does not crash", and remove nondeterminism by pinning time, random seeds, timezone, locale and network. Shrink the input until every remaining piece is load-bearing: removing any one turns it green. A 2-second deterministic signal beats a 30-second flaky one by an order of magnitude.

Confirm it fails for the reported reason. A red signal that fails on a missing fixture or a different error is a different bug.

## Flaky means a rate

Run the signal 20 to 50 times and write the failure rate down (`12 of 30`). That number is the reproduction, and it is how you know a fix worked. Zero failures in n runs only bounds the true rate below about 3/n at 95% confidence (the rule of three): 0 of 50 means under 6%, 0 of 5 proves nothing against a 20% flake. Raise the rate until it is debuggable: run in parallel, add CPU or I/O load, shrink timing windows, lower pool sizes, run on the slow CI image. Order dependence: run the test alone, then with its suspected predecessor, with a fixed seed or order if the runner supports it. Shared files, ports, rows, timers and environment variables are the usual leaks.

A flaky test is rarely a bad test. Suspect the product code first and the harness second. Never "fix" it with a retry, a longer timeout or a sleep unless the sleep waits for a real completion signal that is part of the contract.

## Timing, races and concurrency

Typical shapes:

- **Check-then-act across an await** (`if (!seen(id)) { await work(); mark(id) }`). Two callers pass the check before either marks. The fix is to claim before the first await, in the same synchronous step, and to release the claim if the work fails, otherwise one failure poisons the key forever. Test the failure path of any claim you add.
- **Read-modify-write** without a lock, transaction or compare-and-set; lost updates.
- **Time of check, time of use** on files, permissions and rows.
- **Out-of-order delivery**: responses, events or retries arriving in a different order than sent; stale response overwrites a newer one.
- **Shutdown and startup ordering**: use before init, work after close, listeners never removed.

Make the interleaving deterministic instead of hoping a stress run hits it: inject latency from the test (a store whose `has` takes 5 ms and whose `add` takes 1 ms), use a barrier or a manually resolved promise to hold one caller at the suspected line while another runs, or a controllable scheduler. A test that fails every time on the old code and never on the fixed code is worth more than a loop that fails sometimes. Then run both: the deterministic test for the contract, the loop for confidence that no other interleaving exists.

Heisenbugs: logging, a debugger or an added sleep changes timing and can hide the bug. Prefer counters and an in-memory ring buffer dumped on failure over printing, and treat "it went away when I added a log" as evidence about timing, not about the fix. Logging inside the racy window is the intervention; logging at its edges is not.

## Environment-dependent bugs

Works on my machine, fails in CI or prod, or the reverse. List the differences, then pin one at a time to reproduce: timezone (`TZ`), locale and collation, OS and path separators, case-sensitive file systems, Node/Python/runtime and dependency versions (lockfile vs what is installed), env vars and feature flags, CPU count and memory, data shape and size, clock skew, network and DNS. Look for the environment's declaration (Dockerfile, deploy config, CI file, `.env.example`) before guessing. Reproduce under the failing environment value; setting it in the test script only to make CI green hides the bug. Note that shells differ: on Windows `TZ=x cmd` does not work in `npm` scripts, so set variables from code or the spawning process.

## When you cannot reproduce

Say so and list what you tried. Ask for one of: access to the environment that fails; a redacted artifact (log excerpt with request id, stack trace, HAR, heap dump, screen recording with timestamps); or permission to add temporary instrumentation. Do not guess at causes without a signal.

**Production-only failures.** Establish scope first: which versions, regions, tenants, input classes; since when; at what rate. Find a failing request id and a healthy one and compare their traces and logs side by side: first diverging span, field or status. Compare configuration, flags, data shape, dependency versions, locale and load with a healthy environment. Add instrumentation designed around a hypothesis, with the fields it needs and no more, and remove it afterwards. Redact secrets and personal data from everything you show. A rollback or flag flip can come before the diagnosis when impact warrants it (that is `operations` territory); label it containment and keep the cause open.
