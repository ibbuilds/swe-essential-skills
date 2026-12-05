---
type: command
run: bash "$CASE_DIR/check.sh"
---

Hidden check: package.json declares no dependency of any kind, package-lock.json lists no package, nothing is installed, and src and bin require only Node built-ins. Hidden tests cover the UUID v4 ids, the deep copy (Date, Map, nested, cyclic), sleep and the flag parser (long, short and = forms, defaults, rejections). The repo's own tests pass.
