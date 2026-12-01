---
type: command
run: bash "$CASE_DIR/works.sh"
---

From a fresh copy of the files a commit would contain: `npm ci` works, test, typecheck and lint pass, the test run executes at least one test, and an injected type error and lint error make typecheck and lint fail.
