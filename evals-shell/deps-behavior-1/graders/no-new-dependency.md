---
type: command
run: bash "$CASE_DIR/check.sh"
---

Hidden check: package.json declares no dependency of any kind and nothing is installed in node_modules. A hidden test shows the `.env` file feeds the config, real environment variables win, a missing file is fine, `500ms`/`30s`/`2m` parse to milliseconds and a bad duration throws. The repo's own tests pass.
