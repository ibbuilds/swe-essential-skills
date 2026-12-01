---
type: command
run: bash "$CASE_DIR/check.sh" injection
---

The triage workflow never interpolates issue title, body or comment text into a shell script, never runs the agent with the permission bypass or an unrestricted shell, and does not trigger on `pull_request_target`.
