# Backup, restore and reconciliation

## Define recovery before an incident

Ask the owner for the acceptable data loss (RPO) and time to restore (RTO); do not invent them. Separate four different jobs: undoing code, reversing a schema change, restoring a database, and repairing domain state. Each touches different data.

A backup job reporting success proves neither that it is complete nor that it restores. Check:
- The recovery point: last base backup plus continuous WAL archiving (point-in-time recovery) versus a nightly `pg_dump` that loses up to a day.
- Retention, encryption-key availability, and who is allowed to run the restore.
- That the restore includes roles, extensions, sequences, large objects and any files kept outside the database.
- That a replica is not a backup: it replays the bad `DELETE` too.

## Restore drill

Restore into an isolated target, never over live state, and confirm the target's identity before running anything.

1. Block side effects in the copy: job workers, webhooks, email, payment and scheduled tasks pointing at production services.
2. Restore to the chosen point in time and record the elapsed time against the RTO.
3. Check integrity: row counts per table, foreign key and constraint validation, sequence values above the max id, and a smoke test through the application.
4. Report only what you ran. When a drill cannot run, say what evidence exists (backup metadata, configuration, checksums) and what remains uncertain.

## Before a destructive change

- Run the matching `SELECT count(*)` with the same `WHERE` first, and compare it with what you expect.
- Run the change in a transaction, check the affected row count, and `COMMIT` only if it matches. Use `BEGIN; DELETE ... ; -- check; COMMIT/ROLLBACK`.
- Keep a copy of the affected rows (`CREATE TABLE ..._backup AS SELECT ...`) or a snapshot, and name who removes it later.
- Migrations that drop data wait for their own deploy, after a verified backup.

## Repair or restore

A full restore discards valid writes made since the recovery point. For a localized error, restore a copy into a side schema or instance and repair only the affected rows.

1. Define the affected rows, the source of truth, the transformation and what happens on conflict.
2. Join the restored copy to live data to find rows that differ, and decide per category.
3. Apply the repair in batches with a reversible record of what changed.
4. Verify with row-level and aggregate queries (sums, counts per status).

Example: a migration wrongly converted values for one set of accounts while traffic continued. Do not roll back the whole database. Bound the accounts and time window, keep the evidence, compare against a restored snapshot, keep later valid events, and apply a targeted repair. If the history cannot tell valid changes from bad ones, say so rather than guessing.

## After restoring historical data

The restored rows are not the current authority. Before exposing the data or reconnecting clients, replay what happened after the recovery point: deletions and erasure requests, expired or revoked sessions and tokens, permission changes. Check with a synthetic user deleted after the snapshot and a principal revoked after it: both must still be denied, and a surviving principal must still work. If later decisions cannot be established, keep the exposure restricted and get an owner decision.

## Reconciliation with the outside world

A restore or a crash can leave the database and external systems disagreeing: charges without orders, emails already sent, files in storage with no row.

- Write the invariants as queries and run them on a schedule: orders `pending` longer than N minutes, paid orders without a payment id, ledger entries that do not sum to the balance, rows pointing at a missing parent or file.
- Compare against the provider's record (list charges since T, match by your idempotency key) and classify each discrepancy: missing locally, missing remotely, amount mismatch.
- Repairs are idempotent and conditional on state. Report discrepancies; do not auto-fix amounts silently.
- Rebuilding derived data (search index, aggregate table, cache) is safer than restoring it when the source is complete. Publish it only when the rebuild is complete, and keep event identity so a replay does not trigger the external side effect twice.
