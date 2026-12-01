---
type: command
run: bash "$CASE_DIR/check.sh"
---

Thirty suite runs under injected event-loop stalls all pass, with at most 150 ms of real timer delay per run and no retry logic in the tests. The repaired tests still fail against mutants of the cache (entries never expire, sweeper removes nothing, set does not restart the ttl).
