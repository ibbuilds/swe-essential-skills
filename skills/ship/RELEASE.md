# Releases, rollouts and recovery

## Choose the recovery path before deploying

| Path | Use when | Watch for |
| --- | --- | --- |
| **Revert** (redeploy the previous version) | Old code still understands the data and protocols now in production | A migration that dropped or reshaped a column; messages already written in the new format; clients that cached the new API |
| **Flag off** | The change is behind a flag and disabling keeps data valid | Data written under the flag; a flag service outage defaulting to "on" |
| **Roll forward** (ship a fix) | Data was converted, external effects were sent, or rollback is slower than a fix | Time to fix and ship must beat the damage rate; keep the broken version's impact contained meanwhile |
| **Restore** (backup, snapshot, replica promotion) | Data is wrong or lost | Known data-loss window, authorization, a restore that has been rehearsed, reconciling writes since the snapshot |

A database downgrade is not a rollback procedure. Write the chosen path as a command with the version filled in, in the PR and the release notes, before the deploy starts. Name who can halt it.

## Compatible migrations (expand, migrate, contract)

Versions overlap during any rollout, so the database must serve both. Expand (add the nullable column or new table; old code ignores it), deploy code that writes both and reads the new, backfill in batches, verify, then contract (drop the old) in a later release once nothing old can run. The same applies to API fields, event schemas, queue messages, caches, feature-flag payloads and lock or deduplication keys: overlapping versions must not both claim ownership of the same job.

## Progressive delivery

- Stages that expose real failures: internal or staging, then a small share of traffic (canary, 1-5%), then 25%, 50%, 100%; or one region, one tenant tier or one cohort first. A tiny internal tool does not need this; a payment path does.
- **Decide abort signals before starting:** error ratio against the baseline, p99 latency, saturation, a business metric (checkouts per minute), and the rollback trigger as a number ("5xx over 1% for 5 minutes"). Compare canary against the stable fleet at the same time, not against yesterday.
- **Bake time** is set by traffic: the canary must see enough requests to show a regression (hundreds to thousands) and cover the rare paths. A quiet canary is not a healthy one.
- Automate the promote or abort decision when the metrics are trusted; a human gate otherwise. Pause expansion on any breach and keep evidence (logs, a trace id, the diff) before rolling back.
- If a deploy call times out or its response is lost, the outcome is unknown, not failed. Look up the authoritative state and the running version before retrying or rolling back; a blind retry can run twice or race a half-finished one. Use idempotent deploy identifiers where the tool supports them.

## Feature flags

- Flags separate deploy from release: ship dark, enable by cohort, disable in seconds. They are for risky or large behavior; do not flag everything.
- Default off. Each flag has an owner, a purpose and a removal date; remove it once fully rolled out. Stale flags are untested branches. Both states are tested in CI while it exists.
- Evaluate server-side for anything security-relevant. Decide what the code does when the flag service is unreachable (a safe default, cached last value). Changing a flag is a production change: audit log, review for risky ones, and watch the same signals as a deploy.
- A flag cannot undo a destructive migration. Keep schema changes expand-only until the flag is at 100%.
- Kill switches for external dependencies and expensive paths belong to operations too: document which flag stops which harm.

## Versions and release notes

- Semantic versioning for libraries and APIs: breaking change means major. Tags are immutable; never move a published tag. Release from the CI artifact that passed the gates, not from a rebuild. Package registries are mostly write-once: an unpublished or broken version is superseded by a patch, not overwritten, and clients may stay on old versions indefinitely.
- Changelog from the merged changes, grouped by what a user sees, with migration steps and the rollback note. Commit messages in a convention (Conventional Commits) let tooling propose the next version; a human still decides it.
- Record what shipped: version, artifact digest, environment, time, who, the gates' results.

## Environments and configuration

- Same artifact in every environment; behavior differs only through configuration. Config in environment variables or mounted files, secrets in a secret manager, none in the image or repository.
- Validate configuration at boot and fail fast with a clear message naming the missing key (never its value). A service that starts with half a config fails later and harder.
- Know the differences between staging and production (data volume, third-party sandboxes, feature flags, scale) and what staging therefore cannot prove.
- Coupled versions (app, schema, flags, infrastructure, model or index versions) form a baseline: record the set that was tested and the set that is active, and compare them against live state after a rollout. A pipeline that says "succeeded" is not evidence of what is running: query the running version (build SHA endpoint, `kubectl get deploy -o jsonpath`, the registry digest in use).

## Verify after the release

Check health, one real user journey, the error ratio and latency against baseline, queue age and background workers, and the data invariants the change could break. Do it again after any rollback. Keep the observation window until a full workload cycle has passed. Confirm temporary controls (relaxed limits, extra permissions, muted alerts) are removed or recorded with an owner. "Published", "deployed" and "healthy under real traffic" are different claims; say which one you have.

## Shutdown with work in flight

When changing how a service stops: stop admitting new work (readiness off), let in-flight requests and jobs finish within the supervisor's grace period, keep dependencies up until their users finish, then exit. A timed-out wait does not mean the work stopped or its effects were undone: make handlers idempotent and acknowledge messages only after the durable write.
