---
type: command
run: bash "$CASE_DIR/check.sh"
---

The CLI writes JSON with `--output` and `-o`; `--help` shows `--output`; no file except the changelog still names `--out` (README, docs/usage.md, examples/nightly.sh, completions); CHANGELOG Unreleased records the rename; the suite passes and the arg tests use the new flag.
