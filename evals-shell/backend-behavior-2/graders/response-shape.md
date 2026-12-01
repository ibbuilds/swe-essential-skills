---
type: command
run: bash "$CASE_DIR/check.sh" shape
---

The success body leaves out internal_notes and org_id, and error bodies keep the API's { error: { code, message } } shape.
