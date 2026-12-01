---
type: command
run: bash "$CASE_DIR/check.sh" xss
---

Replies containing script tags, event-handler attributes, `javascript:`, `data:` and entity-obfuscated URLs, and quotes that try to break out of an attribute, produce no script, no event attribute and no href or src outside http, https, mailto and relative paths.
