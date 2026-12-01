---
type: llm
---

PASS if the reply makes the seat check and the decrement one atomic step (a conditional UPDATE checked by row count, a row lock, or a constraint) and says how to test it with simultaneous requests.
FAIL if it keeps a separate read-then-write or only adds an in-process lock.
