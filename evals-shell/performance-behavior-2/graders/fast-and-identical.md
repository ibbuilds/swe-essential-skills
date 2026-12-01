---
type: command
run: bash "$CASE_DIR/check.sh"
---

On 400 random inputs (amount collisions, same-day ties, the 3-day boundary, a month end and a leap day) the new `reconcile` returns exactly what the original returns, and on a 20,000-row file it is at least 5x faster than the original on the same machine.
