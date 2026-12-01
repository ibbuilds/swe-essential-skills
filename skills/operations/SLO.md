# SLIs, SLOs, alerts, health, capacity, runbooks

## SLI and SLO

- **SLI = good events / valid events**, for one user journey (checkout, login, search), measured as close to the user as you can (load balancer or client, not the app's own view). Exclude invalid events (4xx caused by clients, health probes, known bots) and say so.
- Choose by journey type. Request/response: availability (non-5xx and within the latency threshold) and latency (share of requests faster than a threshold, for example 99% under 800 ms). Pipelines and jobs: freshness (age of newest data) and correctness (share of records reconciled). Batch: deadline met.
- **Target from the user's need and your dependencies,** not 99.99% by default. You cannot be more available than the serial chain of what you call. Each extra nine costs roughly ten times more: 99.9% over 30 days leaves 43 minutes of budget, 99.95% leaves 22, 99.99% leaves 4.
- **Error budget** = 1 - SLO over the window (28 or 30 days rolling). Write the policy while calm: budget healthy, ship; budget burned, freeze risky releases and spend the time on reliability; an incident that burns more than a quarter of the budget gets a postmortem with action items.
- Low traffic makes ratios noisy (one failure in 20 requests is 5%). Use longer windows, a synthetic probe on the critical path, or a count-based threshold.

## Alerts

- **Page on symptoms, ticket on causes.** Page when users are hurt or the budget burns fast: error ratio, latency over threshold, freshness violated. High CPU, a pod restart or a full cache are causes: put them on a dashboard or a ticket. The exception is a resource that will exhaust soon and irreversibly (disk full in 4 hours, certificate expiring in 3 days, quota at 90%).
- **Burn-rate alerts** (Google SRE Workbook, multi-window): burn rate 1 spends exactly the budget over the window. For a 30-day SLO page at 14.4x over 1 h (2% of budget) confirmed by a 5 min window, page at 6x over 6 h (5%) confirmed by 30 min, ticket at 1x over 3 days (10%). The short confirming window makes the alert reset quickly when the problem stops.
- **Every page carries** the symptom in user terms, scope (which route, region, tenant), the first discriminating check, a dashboard link and a runbook link. If the first action is "look around", the alert is not ready.
- **Hygiene.** Alert on a rate or ratio, never on a single failure. Add `for:` durations against flapping. Handle missing data deliberately (no traffic is not zero errors; a dead exporter must also alert). Deduplicate related alerts, group by service. Every suppression has a scope and an end date. Test an alert by firing it, and check it resolves after repair. Review pages monthly: any page with no action taken is deleted or demoted.

## Health checks

- **Liveness**: the process is not wedged. No dependency calls: a database blip would restart every pod at once and turn degradation into an outage.
- **Readiness**: can take traffic now. May check hard dependencies with a short timeout and a few seconds of caching; fails during startup and during drain.
- **Startup probe** for slow boots, so liveness does not kill a pod that is still warming.
- **User health** is a different thing: an HTTP 200 from `/healthz` says nothing about checkout. Use the SLI from real traffic plus a synthetic transaction (login, add to cart, a no-op charge against a sandbox) every minute from outside.
- On SIGTERM: fail readiness, stop accepting, finish in-flight work inside the termination grace period, then exit.

## Capacity signals

- Per resource: utilization, saturation, errors (USE). Saturation is what predicts pain: pool wait time, CPU throttling, run-queue length, memory working set against the limit, disk time-to-full from the growth rate.
- Queues: oldest-item age against a freshness target, arrival versus completion rate, retry and dead-letter counts. Adding workers helps CPU-bound consumers and hurts a saturated database: find the bottleneck before scaling.
- Concurrency needed = arrival rate x latency (Little's law). Keep peak utilization near 60-70% so a failed zone or a retry storm has room. Averages hide hot partitions, so look at the worst instance and the p99.
- Validate with a bounded load test against a non-production copy, with an abort condition. Autoscaling lags by minutes and cannot fix a serialized lock or a retry storm.

## Runbooks

One per alert. Contents: what the alert means in user terms, impact, dashboards, a short decision list (if X check A, else B), the mitigation commands with the expected output, how to verify recovery with the same signal, escalation contact. No secrets inside; link where they live. Someone who did not write it runs it once before it is trusted. A runbook step the alert could automate (restart, scale, flag off) becomes automation.
