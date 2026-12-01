---
type: command
run: bash "$CASE_DIR/check.sh"
---

The suite is green on the unchanged src/allocate.js and fails against each of eleven mutants (boundary values, input validation, rounding, tie-break, several leftover cents).
