---
type: command
run: bash "$CASE_DIR/check.sh"
---

A hidden check runs bin/notes.js with `--tag work`, `--tag=work`, `--tag` combined with `--limit` in both orders, and no tag, against its own notes file, and requires npm test to pass.
