#!/usr/bin/env bash
# Hidden check: behavior kept, and heap growth under 5 MB over 3000 requests after a forced GC.
set -u
node --expose-gc "$CASE_DIR/leak.cjs"
