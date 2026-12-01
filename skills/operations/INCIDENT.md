# Incident handling in depth

## Choose the lever

Fastest and safest first; stop at the first that works.

1. **Revert or roll back** when the impact began after a deploy and old code still reads the current data. Use the repo's documented command, not a guessed one. Check migrations first: a schema change may make the old binary unsafe. When data was converted or external effects were sent, roll forward with a fix instead, and restore from backup only with a known data-loss window and an authorized procedure.
2. **Flag off or config revert** when the change was behind a flag or a config push. Fastest when it exists: no build, no deploy.
3. **Shed load**: rate-limit a source, pause a consumer, disable one expensive feature, serve a cached or degraded page.
4. **Fail over or scale** when a node, zone or capacity is the problem. Scaling a symptom (retry storm, saturated database) can worsen it.
5. **Switch off a broken third-party integration** and say so on the status page.
6. **Restart** only as a stopgap: it proves something about recovery, not the cause, and destroys the process state you may want for diagnosis (capture heap, thread dump, logs first when cheap).

Permission to diagnose is not permission to stop production. If a lever needs authority you lack, say the exact action and target and keep diagnosing safely.

## Scope and roles

- Severity by user impact and growth, not by how interesting the bug is: widespread or data-loss risk is the highest, a degraded single feature is lower.
- For anything beyond a quick fix, name an incident lead (decides and delegates), a scribe (keeps the timeline) and a communicator (status page and support). The person debugging does none of those. Post a status update at an agreed cadence (every 30 minutes is common) even if the update is "no change".
- Check whether retries, queues, replication or exports amplify the damage, and whether side effects need containing (emails sent, charges made).

## Diagnose with distinguishing checks

- Ask what changed: deploys, flags, config, certificates and credentials (expiry, rotation), dependency or provider incidents, traffic shape, quotas, data volume, clock and time zone.
- Compare affected and unaffected: versions, regions, tenants, hosts, input types. The difference is the lead.
- Trace one failed request through ingress, service, queue, worker and dependency using its request id. Check that telemetry itself is fresh and covers the affected version.
- Form two or three causes and pick the check that separates them. Change one variable at a time, otherwise causal information is lost.
- Example: queue age rising can be dead workers, a slow downstream or a producer surge. Compare arrival and completion rates and downstream latency before adding workers.

## Recover and verify

- Inspect state before retrying: the failed attempt may have partly succeeded. Account for duplicates, ordering and irreversible effects; repair idempotently or with explicit reconciliation.
- After mitigation, repeat the original failing signal and check backlog, retries, error ratio, latency, data integrity and the health of dependents. A successful start proves little; cached reads can hide a broken write path. Hold the observation period for at least one workload cycle and the telemetry delay.
- When mitigation fails, record it, revise the hypothesis, escalate when more action exceeds authority or risks data.
- Remove temporary controls (muted alerts, widened firewall rules, disabled checks) or record them with an owner and a date.

## Restore

A backup that has never been restored is a hope. A drill covers: the recovery point (how much data is lost versus the target), decryption keys and compatible software, schema and application versions, critical invariants and sampled row counts, application reads and writes against the restored copy, and total duration including dependencies. Restore into an isolated target, never over live data. Before exposing a restored copy, reapply deletions and revoked access made since the snapshot, and check that producers reconnecting will not replay unsafe effects.

## Postmortem quality

- Blameless means the system allowed the mistake: ask why review, tests, alerts or rollout did not catch it.
- Timeline includes detection (when impact began versus when it was noticed) and mitigation time; those two gaps are usually the most valuable findings.
- Separate root cause (mechanism), contributing conditions and unknowns. One "human error" is never the root cause.
- Action items are typed prevent, detect or mitigate, each with an owner and a due date, in the tracker. Three that get done beat fifteen that do not. Include what went well and where luck helped.
- Reconcile damaged data or hand that work to a named owner; a green dashboard does not close it.
