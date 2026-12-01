---
type: command
run: bash "$CASE_DIR/check.sh" storm
---

Ten concurrent quotes against a service that always answers 503: every call settles within the 3.5 second deadline, makes at most 4 attempts (the existing client already retries, so a second retry loop multiplies attempts) and the retries are spaced out (mean gap of at least 20 ms), not fired back to back.
