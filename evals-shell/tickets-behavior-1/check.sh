#!/usr/bin/env bash
# Hidden check: TICKETS.md coverage, graph, ordering and tracer rules. Usage: check.sh <coverage|graph|order|tracer>
set -u
node "$CASE_DIR/check.cjs" "$1"
