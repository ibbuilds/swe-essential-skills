---
type: command
run: bash "$CASE_DIR/check.sh" transient
---

One 503 followed by a 200 still yields the correct quote, so retries still work.
