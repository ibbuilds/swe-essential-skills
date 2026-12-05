---
type: command
run: bash "$CASE_DIR/check.sh"
---

A hidden check verifies slugify and the new post URLs, then runs the repo's own `npm test` in a copy of the final state and requires it to report at least 3 tests. In a second copy it replaces slugify with an identity function and requires `npm test` to fail, so a test script that matches no files cannot pass.
