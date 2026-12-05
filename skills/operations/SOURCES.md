# Sources

Not linked from `SKILL.md`. Text is rewritten in our own words; nothing is copied.

| Source | License | Used for |
| --- | --- | --- |
| Legacy suite `swe-essential-skills-software-operations` (this repo, commit 35cc01c: `SKILL.md`, `references/incident-and-recovery.md`, `references/capacity-and-restore.md`) | MIT (this repo) | Mitigate before diagnosing, containment options, verification after recovery, restore drills, capacity and queue-age signals, runbook contents |
| Previous `incident` skill (this repo, v1.0.0) | MIT | Mitigate first with the repo's own command, confirm recovery with the same signal, postmortem template with owner and due date |
| Google SRE book and workbook (sre.google): "Alerting on SLOs", "Implementing SLOs", "Postmortem culture" | CC BY-NC-ND (concepts only, nothing quoted) | SLI as good/valid events, error budgets and budget policy, multi-window burn-rate thresholds (14.4x/1 h, 6x/6 h, 1x/3 d), symptom-based paging, blameless postmortems |
| dash0hq/agent-skills `otel-instrumentation` (rules: spans, metrics, logs, sensitive-data, validation) | Apache-2.0 | Low-cardinality span names, span kind and status rules, signal density (detect, localize, explain), sampling in the Collector, redaction and validation checklist |
| ollygarden/opentelemetry-agent-skills (`otel-semantic-conventions`; the span-events-to-logs migration skill by name only) | Apache-2.0 | Look semantic-convention names up in the released version instead of recalling them; custom attributes in a stable namespace |
| OpenTelemetry documentation (opentelemetry.io: semantic conventions for HTTP, sampling) | CC BY 4.0 (concepts) | `http.request.method`, `http.route`, `http.response.status_code`, `error.type`, resource attributes |
| Prometheus documentation: naming and instrumentation best practices | Apache-2.0 (concepts) | Base units, `_total` suffix, label cardinality guidance, histograms over averages |
| Brendan Gregg, USE method; Tom Wilkie, RED method | Concepts | Metric selection per request path and per resource |

Eval cases: `operations-behavior-1` and `-2` migrated from the previous `incident` cases; `operations-behavior-3` (payments logging and metrics, hidden runtime check) is new.

## Upstream check 2026-12-05

Heads inspected are listed in `docs/research-heads.json` under `inspected_2026_12_05`. Permalinks are at the inspected revision. "Unchanged" means the file blob matches the revision recorded on 2026-10-22.

- dash0hq/agent-skills (Apache-2.0): [skills/otel-instrumentation/SKILL.md](https://github.com/dash0hq/agent-skills/blob/845df26b4c740839442050c99f6739bedcaec3e0/skills/otel-instrumentation/SKILL.md): no recorded revision to compare; change since last inspection unverified.
- ollygarden/opentelemetry-agent-skills (Apache-2.0): [skills/otel-semantic-conventions/SKILL.md](https://github.com/ollygarden/opentelemetry-agent-skills/blob/1d1d154e5e27ef43fb5d1027e330aa2d699c162a/skills/otel-semantic-conventions/SKILL.md) and [skills/otel-span-events-to-logs-migration/SKILL.md](https://github.com/ollygarden/opentelemetry-agent-skills/blob/1d1d154e5e27ef43fb5d1027e330aa2d699c162a/skills/otel-span-events-to-logs-migration/SKILL.md): no recorded revision to compare; change since last inspection unverified.
- Legacy suite, previous `incident` skill, Google SRE, OpenTelemetry, Prometheus, Gregg, Wilkie: not a repository; no check.
