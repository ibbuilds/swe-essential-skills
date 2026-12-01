---
type: command
run: bash "$CASE_DIR/check.sh" privilege
---

Every job that handles issue text has an explicit `permissions:` block with no `contents: write` and no `write-all`, the workflow has a job timeout, and no API key is written into the file.
