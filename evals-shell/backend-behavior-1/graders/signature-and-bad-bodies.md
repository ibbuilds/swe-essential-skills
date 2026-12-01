---
type: command
run: bash "$CASE_DIR/check.sh" auth
---

Missing or wrong signatures are 401 with no effect, the signature is checked on the raw bytes as received (a pretty-printed body is accepted and a tampered one rejected), and signed but malformed bodies are 400, not 500.
