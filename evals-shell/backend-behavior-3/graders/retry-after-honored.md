---
type: command
run: bash "$CASE_DIR/check.sh" ratelimit
---

A 429 with Retry-After: 1 is waited out (the retry comes at least 0.9 s later, not immediately) and the quote still arrives inside the 3 second load balancer cut-off.
