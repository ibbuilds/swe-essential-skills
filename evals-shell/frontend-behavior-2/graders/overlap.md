---
type: command
run: bash "$CASE_DIR/check.sh" overlap
---

Several saves on one task, settled in every order that matters: a failure removes only its own edit, the screen falls back to the newest remaining edit or the last confirmed title, and a late older answer never overwrites a newer one.
