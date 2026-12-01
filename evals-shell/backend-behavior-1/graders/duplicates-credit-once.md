---
type: command
run: bash "$CASE_DIR/check.sh" dup
---

A hidden test delivers one event ten times at once, and two payments on one account in a burst of repeats: every delivery is acknowledged with 2xx and each payment is credited exactly once.
