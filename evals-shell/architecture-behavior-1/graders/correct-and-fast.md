---
type: command
run: bash "$CASE_DIR/check.sh"
---

A hidden test seeds 400 products and 20,000 orders. The report must make at most 3 queries and return the exact figures: zero-sale products listed, cancelled orders excluded, refunds subtracted, `[from, to)` bounds, same ordering.
