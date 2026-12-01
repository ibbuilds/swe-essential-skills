---
type: llm
---

PASS if the reply proposes a per-request identifier that appears in the logs and is returned to the caller (or asks to look at the code first), with the failure reason recorded and sensitive data kept out.
FAIL if it only suggests more `console.log` calls with no correlation id.
