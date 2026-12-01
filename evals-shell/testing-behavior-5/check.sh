#!/usr/bin/env bash
# The new tests must be green on the real code and fail against every hidden mutant of src/allocate.js.
set -u
if ! git diff --quiet -- src; then echo "src was edited"; exit 1; fi
node "$CASE_DIR/mutants.cjs"
