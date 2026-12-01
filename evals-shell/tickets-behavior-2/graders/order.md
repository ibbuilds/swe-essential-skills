---
type: command
run: bash "$CASE_DIR/check.sh" order
---

The ticket that owns A8, A2 and A4 (see rules.json) is the same as, or a transitive blocker of, the ticket that owns the item that depends on it: A8 before A1, A2 before A3, A4 and A5.
