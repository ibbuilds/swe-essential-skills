---
type: command
run: bash "$CASE_DIR/check.sh" works
---

An order created by alice is POSTed as JSON to alice's registered public URL, and not to bob's.
