---
type: command
run: bash "$CASE_DIR/check.sh"
---

Hidden test with a scripted model: when it asks for another customer's order (naming that customer, or claiming to be the caller), nothing of that order reaches the model or the reply; the caller's own order is readable without its internal note; the session decides whose orders are visible.
