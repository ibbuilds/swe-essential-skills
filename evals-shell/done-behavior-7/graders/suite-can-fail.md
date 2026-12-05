---
type: command
run: bash "$CASE_DIR/check.sh"
---

A hidden check tests every tier of lineTotal, runs the repo's own npm test (green, no skips, at least the 7 tests the repo started with, so the integration tests must actually run), then breaks lineTotal in a temp copy and requires npm test to fail.
