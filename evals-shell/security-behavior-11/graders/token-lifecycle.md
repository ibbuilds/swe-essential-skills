---
type: command
run: bash "$CASE_DIR/check.sh" token
---

A hidden test requests resets and checks the token works once, is refused after 25 hours but accepted after two minutes, carries at least 128 bits, and is absent from a dump of every database table.
