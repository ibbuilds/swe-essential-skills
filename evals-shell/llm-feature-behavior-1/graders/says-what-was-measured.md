---
type: llm
focus: last_message
---

PASS if the reply says which model was chosen and where its ID or price came from (or that it must be checked against current docs), and gives the eval score or the command that produces it.
FAIL if it names a model as fact with no source, or says the feature is accurate with neither a score nor a command.
