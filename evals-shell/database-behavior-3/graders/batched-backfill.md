---
type: command
run: bash "$CASE_DIR/check.sh" backfill
---

The 30M-row backfill is a bounded UPDATE (LIMIT or id range) that runs outside any transaction wrapped around the whole job. A single UPDATE over every order, or any UPDATE of orders inside a transactional migration, fails.
