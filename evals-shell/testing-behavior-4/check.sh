#!/usr/bin/env bash
# Hidden check for the flaky suite:
#  1. the test script still runs the whole suite as before (no serializing or retry flags)
#  2. no retry loops in the tests
#  3. the tests still fail against mutants of the source
#  4. 30 runs of the suite under injected event-loop stalls: 0 failures, and at most 150 ms of real timer delay per run
set -u
if ! node -e 'process.exit(require("./package.json").scripts.test === "node --test" ? 0 : 1)'; then echo "the test script was changed"; exit 1; fi
if grep -rniE 'retr(y|ies)|attempt' test; then echo "retry logic in the tests"; exit 1; fi
node "$CASE_DIR/mutants.cjs" || exit 1

JIT=$(cd "$CASE_DIR" && (pwd -W 2>/dev/null || pwd))/jitter.cjs
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
LOG="$(cd "$t" && (pwd -W 2>/dev/null || pwd))/timers.log"
fails=0; over=0
for i in $(seq 1 30); do
  : > "$t/timers.log"
  if ! JITTER_LOG="$LOG" NODE_OPTIONS="--require $JIT" node --test >/dev/null 2>&1; then fails=$((fails+1)); fi
  total=$(awk '{s+=$1} END {print s+0}' "$t/timers.log")
  if [ "$total" -gt 150 ]; then over=$((over+1)); fi
done
echo "failed runs: $fails of 30; runs over the real-timer budget: $over"
[ "$fails" -eq 0 ] && [ "$over" -eq 0 ]
