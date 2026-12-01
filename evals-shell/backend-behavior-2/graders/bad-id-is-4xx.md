---
type: command
run: bash "$CASE_DIR/check.sh" input
---

Hidden tests send malformed ids (letters, numbers, SQL text, path traversal, a 3,000 character string, a near-UUID). Each must be a 4xx with a JSON error body, never a 500. A well-formed unknown id is a 404.
