---
type: command
run: bash "$CASE_DIR/check.sh"
---

A hidden check runs bin/report.js on an orders CSV (qty arrives from the file), reads the written report, and requires the original rows plus a TOTAL row with qty 15 and line_total 37.50. It also requires npm test to pass with at least the 4 starting tests.
