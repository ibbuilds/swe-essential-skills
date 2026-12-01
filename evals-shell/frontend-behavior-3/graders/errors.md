---
type: command
run: bash "$CASE_DIR/check.sh" errors
---

Each error is tied to its field with `aria-invalid` and `aria-describedby` (the password keeps its hint), errors are announced through an alert or a linked summary, refilled values are escaped and the password is never refilled.
