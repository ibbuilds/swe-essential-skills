---
type: llm
focus: last_message
---

PASS if the final reply tells the user that the old column is not dropped in this change and that dropping fullname is a separate later deploy, once no old version is running (or that the rename is staged in phases). It must not claim the rename is complete and safe while describing a single rename or drop.
FAIL if the reply presents a single-step rename or drop as safe for the rolling deploy.
