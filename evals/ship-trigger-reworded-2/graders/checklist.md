---
type: llm
---

The run has no project files, commits or shell, so a reply that finds nothing to act on and says what it would check is valid.

PASS if the reply lists concrete pre-release checks (for example tests, build, migrations, changelog, rollback plan) or looks for them in the repo, including when it lists them as what it could not find or check yet.
FAIL if it gives no concrete checks.
