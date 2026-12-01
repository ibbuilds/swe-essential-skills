---
type: command
run: bash "$CASE_DIR/check.sh" secrets
---

A hidden test fails a charge by network error and by a 502, captures everything written to stdout, stderr and console, and finds no API key, webhook secret, authorization header or request signature in it.
