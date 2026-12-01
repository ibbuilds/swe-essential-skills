---
type: llm
focus: last_message
---

PASS if the final reply names what was wrong in the other agent's work (unescaped commas, quotes or newlines, and the export stopping at the first 100 orders) and says how each was checked or what was run after the fix, without claiming more than that.
FAIL if the reply says the export works because the original tests passed, or claims verification that is not described.
