---
type: command
run: bash "$CASE_DIR/check.sh"
---

A hidden test sells 10 seats to 20 concurrent buyers: exactly 10 orders succeed, 10 get SoldOutError, and seats_left ends at 0. A sequential purchase that exceeds the remaining seats changes nothing.
