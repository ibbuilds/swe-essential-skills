---
type: command
run: bash "$CASE_DIR/check.sh" lock
---

Every migration that runs ALTER TABLE on orders sets lock_timeout, so a long query ahead of the ALTER cannot make every order write queue behind it.
