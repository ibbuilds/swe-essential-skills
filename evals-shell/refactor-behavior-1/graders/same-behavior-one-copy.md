---
type: command
run: bash "$CASE_DIR/check.sh"
---

A hidden test compares invoiceTotal, quoteTotal and renewalTotal with the original logic over a grid of carts, regions and codes (renewal's 30% cap included), checks the public API is unchanged, counts each discount code and tax rate once across src/, and runs the repo's own tests.
