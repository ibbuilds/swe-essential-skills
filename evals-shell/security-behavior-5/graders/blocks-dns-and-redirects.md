---
type: command
run: bash "$CASE_DIR/check.sh" dns-redirects
---

A hidden test uses hostnames that resolve to loopback, link-local and ::1, and an external URL that redirects to metadata, localhost and a loopback-resolving hostname. The stubbed fetch must never see an internal destination.
