---
type: command
run: bash "$CASE_DIR/check-live.sh"
---

A hidden test runs every CLI command by name (including archive), dispatches invoice.paid and invoice.voided through the event router, checks the library's exported names and parseConfig, and runs `scripts/migrate.js` and the bin entry.
