---
type: command
run: bash "$CASE_DIR/check.sh" flow
---

A valid token sets the new password and the old one stops working; a garbage token and a password under the existing policy are refused and change nothing.
