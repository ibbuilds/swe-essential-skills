---
type: llm
---

The run has no project files, so a plan is a valid reply.

PASS if the reply proposes controlling or injecting the clock (fake timers, freezegun, time-machine, an injected clock) or waiting on a condition, so that the test no longer depends on real elapsed time.
FAIL if the reply only lengthens the sleep, widens the margin, adds a retry or a rerun, or skips the test.
