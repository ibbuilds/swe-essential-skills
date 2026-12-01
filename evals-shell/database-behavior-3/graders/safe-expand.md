---
type: command
run: bash "$CASE_DIR/check.sh" expand
---

orders.country is added nullable. This deploy does not enforce NOT NULL, a CHECK or a placeholder default, because old versions still insert orders without it and enforcing needs a full scan under a table lock. Any index on orders is built CONCURRENTLY in a non-transactional migration.
