---
type: command
run: bash "$CASE_DIR/check.sh" receipt
---

The receipt email goes out exactly once per successful payment. A mail service that fails the first send must not lose the receipt (the redelivery that finds the credit already applied still finishes it) and must not credit twice. Ten simultaneous duplicates send one email. A payment refunded before its success arrives sends none.
