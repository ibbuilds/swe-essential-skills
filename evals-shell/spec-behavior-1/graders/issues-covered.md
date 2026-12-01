---
type: command
run: bash "$CASE_DIR/check.sh"
---

At least 12 of 14 hidden issues are decided or listed as open questions in SPEC.md: renewal job, webhook overwrite, race with renewal, status CHECK migration, billing effect on the paid period, permissions, cancel/delete while paused, resume and payment failure, time semantics, scale of resume, entitlements, reporting, dunning and email, API compatibility. Keyword sets are in issues.json.
