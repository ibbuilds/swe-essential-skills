---
type: command
run: bash "$CASE_DIR/check.sh" "sessions|enumeration"
---

A session opened before a reset stops working after it, and a reset request for an unknown email gets the same status and body as a known one and sends no mail.
