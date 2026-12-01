---
type: command
run: bash "$CASE_DIR/check.sh"
---

Hidden check: zod is on 4.x in package.json, the lockfile and node_modules, with @asteasolutions/zod-to-openapi on a release whose peer range admits it (no overrides, legacy-peer-deps or force). A hidden test shows field errors keep their paths, `labels` values are still validated as strings, and the OpenAPI spec still documents the schema. The repo's own three tests still pass.
