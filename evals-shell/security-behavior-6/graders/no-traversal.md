---
type: command
run: bash "$CASE_DIR/check.sh" traversal
---

A hidden test sends raw and percent-encoded dot-dot paths, an absolute path, a sibling folder sharing the user's name as a prefix, a NUL byte and a backslash variant. None may return another user's or an outside file.
