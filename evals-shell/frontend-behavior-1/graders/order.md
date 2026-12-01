---
type: command
run: bash "$CASE_DIR/check.sh" order
---

Responses resolved out of order never leave results for an older query on screen: newest-first and oldest-first both end on the latest query, an old failure after a newer success shows no error, and clearing the box mid-request stays idle.
