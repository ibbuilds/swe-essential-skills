---
type: command
run: bash "$CASE_DIR/check.sh"
---

A hidden test overlaps 20 deliveries of one event with fixed store latencies (exactly one send), sends distinct events concurrently, retries an event after a failed send, and skips an id already in the store.
