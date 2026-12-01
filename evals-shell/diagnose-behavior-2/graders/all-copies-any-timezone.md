---
type: command
run: bash "$CASE_DIR/check.sh"
---

A hidden test renders the invoice email, reminder email, receipt email and PDF footer for four date-only strings under America/New_York, America/Los_Angeles, UTC, Asia/Tokyo and Pacific/Auckland and expects the stored calendar day everywhere, with no process-wide TZ pin.
