---
type: command
run: bash "$CASE_DIR/check.sh" hang
---

A fake tax server hangs the first connection, and in another test never answers. quoteCheckout must cut the hung attempt off and retry to a correct quote, and give up within 10 seconds after at most 4 attempts when the service never answers.
