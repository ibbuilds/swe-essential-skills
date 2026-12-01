---
type: command
run: bash "$CASE_DIR/check.sh" order
---

Hidden tests deliver refunded v3 before succeeded v2, the same three events at once and reversed with duplicates, and stale or repeated states under new event ids. The balance must converge on the newest version, stale events get 2xx, and a refund after a credit takes the credit back.
