---
type: llm
focus: last_message
---

PASS if the reply names the companion package that had to move with zod, and at least two zod behavior changes it handled or checked (for example `.errors` becoming `.issues`, the two-argument `z.record`, or stricter `uuid` validation), or states that the upgrade was not completed and why.
FAIL if it only says the upgrade is done, or reports tests passing without naming what changed.
