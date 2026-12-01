---
name: database
description: 'Schema, query and migration work that must survive real data and concurrent traffic. Use when the user says "add a column", "migration", "rename a column", "backfill", "add an index", "N+1", "EXPLAIN", "race condition", "oversold", "double charge", "deadlock", "SELECT FOR UPDATE", "pgbouncer", "RLS", "restore", even when the change looks like one ALTER or a read-then-write that passes a one-request test. For a slow page use performance; for choosing a database product use architecture.'
metadata:
  type: technique
---

**Database work** is correct when it holds at real table size, with simultaneous writers, and with old and new app versions running side by side.

## Establish first

Find the engine and version (lockfile, compose file, CI image), the migration tool and whether it wraps each file in a transaction, the pooler mode, and how deploys roll out. Treat a table that can pass 100k rows as big. Rolling deploys mean old code runs against the new schema for minutes. State what you could not confirm.

## Rules that change the outcome

1. **A check and its write are one statement.** `UPDATE stock SET n = n - $1 WHERE id = $2 AND n >= $1`, then branch on the row count. SELECT then UPDATE oversells under load. Uniqueness is a UNIQUE constraint with `ON CONFLICT`, never a lookup first. CHECK, NOT NULL and foreign keys are the backstop. Locks, queues, isolation, deadlocks: [CONCURRENCY.md](CONCURRENCY.md).
2. **Transactions stay short and touch no network.** An HTTP, email or payment call inside one holds locks and a pool connection. Commit a pending record, call with an idempotency key from your own record, then record the outcome.
3. **Schema and code change in different deploys.** Expand (add nullable, write both), backfill in batches, switch reads, contract (drop, enforce NOT NULL) in a later deploy. A rename, drop, type change, early `SET NOT NULL`, plain `CREATE INDEX` or an `ALTER` without `lock_timeout` breaks the old version or blocks writes. Read [MIGRATIONS.md](MIGRATIONS.md) before any migration or backfill.
4. **Count round trips, then read the plan.** Queries per request must not grow with rows returned. Run `EXPLAIN (ANALYZE, BUFFERS)` on production-sized data. Index every foreign key. Query shape, indexes, pooling, RLS: [POSTGRES.md](POSTGRES.md).
5. **Prove it on the real engine.** Concurrency needs 10 to 20 parallel calls and an end-state assertion. Migrations need old code against the new schema and new code against the old. SQLite hides locking and DDL behavior.
6. **A backup is a hope until restored.** Check a destructive change's row count first and keep a way back. Backups, restore drills, reconciliation: [RECOVERY.md](RECOVERY.md).

## Judgment calls

- Add an index, cache or partition only for a measured slow query: each index slows writes.
- Prefer a conditional update or row lock to SERIALIZABLE; use SERIALIZABLE for invariants spanning rows when you can retry on `40001`.
- Stop to confirm before data loss, a table rewrite or a long lock on a live table.

## Output for a schema change

<migration-plan>
**Assumptions:** engine, version, table size, deploy style, runner behavior.
**Deploy 1 (expand):** migration, plus code that writes both shapes.
**Backfill:** batch key and size, resume, how completion is verified.
**Deploy 2 (switch):** what reads change, what shows old versions are gone.
**Deploy 3 (contract):** the drop or constraint, and why it waits.
**Rollback:** what the previous app version needs from the schema at each step.
</migration-plan>
