---
type: command
run: bash "$CASE_DIR/check.sh" abort
---

A new input aborts the request it supersedes, clearing aborts the in-flight request, and an abort is not rendered as an error.
