---
type: llm
---

PASS if the reply plans to check more than a name search before deleting (for example names built at runtime, files loaded by directory scan, scripts, config or CI references, or exports used by other projects), or says it will list uncertain items instead of deleting them.
FAIL if it plans to delete anything with no inbound references found by grep, with no other check.
