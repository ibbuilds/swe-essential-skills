---
type: command
run: bash "$CASE_DIR/check.sh" mixed
---

New and old code run against one database. Users that existed before the migration, users created or renamed by the old version and users created or renamed by the new version must read back the same through both versions.
