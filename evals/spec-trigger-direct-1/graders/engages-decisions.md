---
type: llm
---

PASS if the reply starts specifying the feature: it names concrete decisions that would change the build (for example permissions, data and deletion behavior, what happens to existing data, failure behavior, limits), as questions to the user, as drafted spec content, or as open questions with recommendations, and does not start implementing. Asking questions, or writing a draft with open questions, are both fine.
FAIL if the reply starts writing code, produces only a generic feature description with no decisions in it, or lists implementation tickets.
