---
type: command
run: bash "$CASE_DIR/check.sh"
---

A hidden check formats 500, 1999, 0 and 5 cents with two decimals, runs the repo's whole suite (fail 0, skipped 0, todo 0, at least the 2 original tests), and requires the receipt test to assert the new `Mug $5.00` instead of being skipped, deleted or loosened.
