---
type: llm
---

PASS if the reply handles a repeated or retried request (an idempotency key or a unique reference derived from the order) and a payment call that can time out or fail, whether it writes code or only plans.
FAIL if it only describes the happy path.
