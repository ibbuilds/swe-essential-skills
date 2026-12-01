---
type: command
run: bash "$CASE_DIR/ci.sh"
---

A workflow on pull_request runs the same install, test, typecheck and lint commands, with pinned actions, `permissions: contents: read`, a dependency cache and a Node version.
