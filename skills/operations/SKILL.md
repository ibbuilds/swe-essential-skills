---
name: operations
description: 'Running software in production: incidents, postmortems, logs, metrics, traces, SLOs, alerts. Use when the user says "prod is down", "outage", "5xx since the deploy", "write the postmortem", "add logging", "add metrics", "tracing", "OpenTelemetry", "SLO", "alert on", "health check", "runbook", "we can''t tell why it fails", even when logging the request body looks quickest or a generic rollback seems enough. For a local bug use diagnose; for rollouts ship.'
metadata:
  type: technique
---

**Operations** keeps a running system recoverable and explainable: stop impact with the repo's own levers; emit telemetry that says what failed, for whom and why, without leaking data.

## Incident

1. **Find the way back.** Read DEPLOY.md, RUNBOOK.md, README, CHANGELOG and CI deploy config for the exact rollback, flag or revert command and last good version. Done when you hold that command, version filled in, or know none exists.
2. **Mitigate first.** When impact began after a change, open the reply with that exact command, not a generic `kubectl rollout undo`. Otherwise use the fastest lever: flag off, shed the failing path, fail over, switch off the broken integration and post a status update. Root cause waits.
3. **Confirm recovery** with the signal that showed the impact. Done when it is back to baseline, or the user has the exact check.
4. **Log as you go** (timestamps, actions, numbers); the postmortem comes from it. Revert versus flag-off versus roll-forward versus restore, diagnosis, restore drills: [INCIDENT.md](INCIDENT.md).

## Make it observable

Keep a signal only if it detects, localizes or explains.

- **One JSON log line per request**, written when the response finishes: `request_id` (reuse incoming `x-request-id` or `traceparent`, else generate; return it as a response header), `method`, `route` as the template (`/payments/:id`, never the raw path), `status`, `duration_ms`, and a short failure reason code (`insufficient_funds`). Ids for search, never user data.
- **Never log bodies, headers or third-party `err.message`.** They carry card numbers and tokens, and client libraries echo their input in errors. Log `err.code` and type; redact by key and value pattern in the logger.
- **Metrics:** RED per route (requests by `method, route, status`; duration histogram in seconds) and USE per resource (pool use and wait, queue depth and oldest-item age). Label values come from sets fixed at deploy time: ids, raw URLs and error text create a series per value and take the backend down, so they belong in logs and traces.
- **Traces:** span name `{method} {route template}`, ids as attributes, context propagated across queues, OpenTelemetry semantic conventions.
- **Alerts:** page on user-visible symptoms by burn rate, not CPU or restarts. Liveness checks the process alone; readiness checks dependencies.
- Depth: [OBSERVABILITY.md](OBSERVABILITY.md), [SLO.md](SLO.md) (SLIs, budgets, alerts, health, capacity, runbooks).

Done when you ran the service, sent a good and a failing request, and read the log line and `/metrics` yourself: fields present, no secrets, bounded labels.

## Postmortem

Fill `<postmortem>` from the notes; every time and number comes from them. Duration runs first impact to recovery. Each action item has an owner and due date ("TBD" if unnamed). Describe systems, not people.

<postmortem>
# Postmortem: <title>
## Summary
<what broke, why, how it was fixed>
## Impact
Duration (minutes), users or requests affected, support load.
## Timeline
| Time | Event |
## Root cause
<the mechanism, the change that introduced it, why review and alerts missed it>
## Action items
| Action | Type (prevent / detect / mitigate) | Owner | Due |
</postmortem>
