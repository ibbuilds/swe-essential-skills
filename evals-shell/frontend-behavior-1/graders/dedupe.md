---
type: command
run: bash "$CASE_DIR/check.sh" dedupe
---

The same text arriving twice (blur) is fetched once, but typing the same text again after an error retries, and typing it again after clearing the box fetches again.
