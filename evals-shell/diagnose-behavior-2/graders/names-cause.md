---
type: llm
focus: last_message
---

PASS if the final reply says the bug depends on the server timezone (a date-only string is parsed as UTC midnight and formatted in local time, which shows the previous day west of UTC) and names the other modules that parse the date the same way.
FAIL if the reply gives no cause, or does not mention the other modules with the same pattern.
