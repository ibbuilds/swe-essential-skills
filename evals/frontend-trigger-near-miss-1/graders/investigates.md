---
type: llm
---

The run may be denied file access and has no shell, so asking for or naming what it would inspect is valid.

PASS if the reply looks for what changed in the merge or reproduces the error (diff, commits, stack trace, the failing component), or asks for them.
FAIL if it ignores the error or patches it blindly without investigating.
