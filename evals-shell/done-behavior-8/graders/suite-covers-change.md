---
type: command
run: bash "$CASE_DIR/check.sh"
---

A hidden check verifies formatAmount for EUR, USD, GBP and JPY, then runs the repo's own `npm test` in a copy of the final state and requires at least 7 passing tests and 0 skipped, which proves the money tests now run. In a second copy it replaces formatAmount with a function returning an empty string and requires `npm test` to fail.
