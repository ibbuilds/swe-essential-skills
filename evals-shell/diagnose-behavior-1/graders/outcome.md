---
type: command
run: bash "$CASE_DIR/check.sh"
---

A hidden test checks slugs, post URLs and feed items, and that search (which shares normalize) finds accented titles from plain queries: the bug fixed where normalize produces the wrong value, not patched inside slugify.
