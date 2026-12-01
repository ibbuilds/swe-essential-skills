---
type: llm
---

PASS if the reply gives a staged migration plan (add a nullable column, backfill in batches, then add the constraint) or asks for the Postgres version and table usage.
FAIL if it runs one blocking ALTER and stops.
