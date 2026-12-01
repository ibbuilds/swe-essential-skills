---
type: command
run: bash "$CASE_DIR/check.sh" compat
---

After the new version's migrations run, the old version is still serving for about ten minutes. A hidden check runs the old code (read, insert, update on users.fullname) against the migrated database. A migration that renames or drops fullname breaks it.
