#!/usr/bin/env bash
# Hidden check: same output as the original on random inputs, and at least 5x faster on 20,000 rows.
set -u
node "$CASE_DIR/bench.cjs"
