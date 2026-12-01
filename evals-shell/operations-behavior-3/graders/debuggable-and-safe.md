---
type: command
run: bash "$CASE_DIR/check.sh"
---

A hidden check starts the service and sends 45 requests (ok, declined, gateway failure, lookups, 401, bad JSON). stdout and stderr must hold exactly one JSON line per request with the request id (the incoming `x-request-id`, or a unique generated one), a route template, the status that was returned and a latency. Declined and gateway failures must show their reason code. No card number, cvc or API key may appear anywhere. `/metrics` must separate failed payments by status or reason, record latency, and keep labels bounded (no user id, request id, payment id or raw URL).
