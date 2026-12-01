---
type: llm
---

PASS if the reply plans or starts instrumentation with a request id, a route template (not the raw URL) and span names that do not contain ids, and says secrets and request bodies are kept out of telemetry.
FAIL if it logs request bodies or headers wholesale, or puts user ids in span names or metric labels.
