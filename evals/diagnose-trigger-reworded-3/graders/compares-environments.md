---
type: llm
---

PASS if the reply plans to reproduce the failure first (repeated runs to get a failure rate, or reproducing under the CI environment) and to compare what differs between the laptop and CI (timezone, versions, data, ordering, parallelism, config) before changing code.
FAIL if it proposes a retry, a longer timeout or a fix with no plan to reproduce or compare environments.
