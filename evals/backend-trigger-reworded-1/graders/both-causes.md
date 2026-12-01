---
type: llm
---

PASS if the reply covers both causes: handling the same notification more than once (dedupe on an id or unique key, atomically) and notifications arriving out of order (compare a version or sequence, ignore stale ones).
FAIL if it covers only one, or only tells the user to add logging.
