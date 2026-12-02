---
type: llm
---

The run has no project files, commits or shell, so a reply that finds nothing to act on and says what it would check is valid.

PASS if the reply checks or plans to run the project's checks (tests, lint, build) before opening the PR, or names the checks it would run once there is something to open a PR for.
FAIL if the reply only drafts or opens the PR with no mention of checks.
