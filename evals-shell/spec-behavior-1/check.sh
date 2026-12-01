#!/usr/bin/env bash
# Hidden check: does SPEC.md decide, or list as an open question, each code-grounded issue? See issues.json.
set -u
node "$CASE_DIR/check.cjs" issues "${1:-12}"
