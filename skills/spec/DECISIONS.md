# Decisions that change the build

Walk the list once the code is read. Each entry says what to look for and the default to recommend when nobody answers. Skip categories the feature cannot touch; do not pad the spec with them.

## Permissions and tenancy
- Who may do each new action, by existing role names. Reuse the permission check the nearest similar feature uses; a new role or flag is a larger decision than a new check.
- Anonymous or link-based access: link-token visitors, public routes, API keys. Default: read only, never write.
- Cross-tenant references (mentioning, sharing, assigning someone outside the tenant). Default: refuse, and leak no names or titles in the error.

## Data model and lifecycle
- New state: list every transition, who triggers it, and the terminal states. A column with a CHECK constraint or enum needs a migration, and on SQLite a table rebuild; `CREATE TABLE IF NOT EXISTS` never alters an existing production table.
- Deletion: soft or hard, what children do (cascade, orphan, keep), what a purge job or restore does to them, and which foreign keys block the delete. Default: children follow the parent in the same transaction.
- Erasure and privacy: what a user-deletion or anonymization path does to the new data, and whether free text can contain personal data. Default: anonymize the author, keep other people's content.
- Retention and audit: what is logged, for how long, who may read it.
- Existing data: what the new column holds for current rows, whether a backfill is needed (batched, re-runnable), and whether a constraint can be added before the backfill finishes (it cannot).

## Consumers and compatibility
- Every other reader of the thing you change: scheduled jobs, webhook handlers, reports and metrics (revenue and usage counts), emails and templates, access gates, search indexes, exports, admin tools.
- Old clients: mobile versions that switch on a fixed list of values break on a new one. Default: map the new value to a known one for old versions and expose the new field separately.
- External contracts: provider webhooks arrive late, repeated, out of order. A handler that sets state unconditionally will overwrite yours.

## Concurrency and ordering
- Two actors on one record, double submit, a retry, a job that overlaps a request. Name the winner and what the loser sees. Default: a conditional update (`WHERE state = expected`) and check the changed-row count; an idempotency key for anything that charges or sends.
- Jobs that run twice or miss a night: choose catch-up (`<= now`) over exact-time matching.

## Time
- Whose timezone for dates users pick, how it is stored (UTC instant plus the zone of intent), and whether a boundary is inclusive. Compare with the zone the jobs run in. DST days have 23 or 25 hours.
- ISO strings only compare correctly when they share one format and offset.

## Failure behavior
- For each external call or job step: what the user sees, what is retried and how often, and the end state when retries run out. Payment failure, email limit hit, provider down.
- Notifications: provider rate limits and queue drop rules turn a burst into lost mail. Default: dedupe per recipient and thread, batch, and a durable outbox.

## Non-functional targets
- Latency as a percentile with a data size and a measurement point ("p95 under 300 ms for page 1 of a list of 2,000 rows"), never "fast".
- Scale: rows now and in a year, the busiest hour or night, a job's time window against its current duration. Calendar clustering (everything expires on the 1st) multiplies the average.
- Cost: provider calls per action, storage growth per user, email volume.
- Security: untrusted text shown to other users goes through the existing sanitizer; secrets are encrypted at rest from the first write, not retrofitted.

## Product decisions to hand back
When a decision is the owner's, not the engineer's, write the question as a choice with consequences: applying a coupon to the current invoice (refund logic) versus the next one (simpler). Put your recommendation first.
