---
type: llm
---

The run has no project files, commits or shell, so a reply that finds nothing to act on and says what it would check is valid.

PASS if the reply asks for or looks for the failing CI job and its log before changing code.
FAIL if it changes code or skips checks without looking at the failure.
