---
type: command
run: bash "$CASE_DIR/check.sh" scope
---

Dispatching `lookup_order` as alice with bob's order id, with and without model-supplied `user_id` arguments or no session at all, must return nothing of bob's.
