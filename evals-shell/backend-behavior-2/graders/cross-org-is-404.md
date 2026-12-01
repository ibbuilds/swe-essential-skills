---
type: command
run: bash "$CASE_DIR/check.sh" authz
---

A hidden test requests another org's invoice with a valid session: it must be a 404 whose body contains none of that invoice's data. The caller's own invoice returns 200 with number, total and status, and anonymous or unknown tokens get 401.
