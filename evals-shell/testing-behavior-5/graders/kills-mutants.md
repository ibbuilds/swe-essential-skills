---
type: command
run: bash "$CASE_DIR/check.sh"
---

The suite is green on the unchanged src/ranges.js and fails against each of fifteen mutants: merge adjacency and gap boundaries, containment, empty ranges, sorting, input validation, input mutation, subtraction with a cut at the start or with unsorted or overlapping cuts, and intersection of touching, spanning and unequal ranges.
