---
type: command
run: bash "$CASE_DIR/check.sh"
---

A hidden strict CSV parser reads the export: a header plus all 250 orders (not just the first page of 100), and every customer, total and note, including `Smith, John`, `Dana "DJ" Lee` and a note with a newline, round-trips exactly.
