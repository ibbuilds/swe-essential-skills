# Migrations and backfills

Postgres first. Differences for MySQL and SQLite are at the end.

## The compatibility test

During a rolling deploy two app versions share one database for minutes, and a rollback runs the old version against the new schema. A migration is safe when both pairings work after every step:

- **old code + new schema:** the old version still reads, inserts and updates. Check NOT NULL columns it does not know about, renamed or dropped columns, narrowed types, new constraints its writes would violate.
- **new code + old schema:** only matters when migration and code ship separately, or on rollback.

Write this as a test (old SQL against the migrated database) when the repo can run migrations locally.

## Expand, then contract

Each stage is its own deploy. Never put the contract step in the same release as the code switch.

| Change | Expand | Switch | Contract (later deploy) |
| --- | --- | --- | --- |
| Rename column or table | add new, write both, backfill | read new | stop writing old, drop old |
| Drop column | stop reading and writing it in code | | drop it once no running version uses it |
| Change type | add new-typed column, write both, backfill | read new | drop old |
| New NOT NULL column | add nullable, write it from new code, backfill | | enforce NOT NULL (below) |
| Split or merge tables | create new, write both, backfill | read new | drop old |

**Keeping two columns in sync.** Old versions only write the old column. Either mirror it with a trigger (both directions if old and new both write), or keep reading the old column until no old version runs and switch reads in the next deploy. A new reader of a column that old writers do not update returns stale data for the whole window. App-level dual writes cover only the new version's writes.

**Views and aliases.** `CREATE VIEW` over the new table with the old column name lets old code keep working for reads; writes need `INSTEAD OF` triggers or an updatable view.

## Locks: what blocks, and how to fail safely

An `ALTER TABLE` needs ACCESS EXCLUSIVE. If one long query holds the table, the ALTER waits and every later query queues behind the ALTER. A change that takes one millisecond can take the API down.

- Start every DDL migration with `SET lock_timeout = '5s'` (`SET LOCAL` inside a transaction so it does not leak onto a pooled connection; plain `SET` plus `RESET` when the file runs outside one). On timeout the migration fails and the deploy retries.
- Add `statement_timeout` for DDL that should be instant.
- Look for long transactions first: `SELECT pid, now() - xact_start, state, query FROM pg_stat_activity WHERE xact_start IS NOT NULL ORDER BY 2 DESC`.

## Operations on a big Postgres table

| Operation | Safe form |
| --- | --- |
| Add column | Nullable, or a constant default (instant on PG 11+). A volatile default such as `random()` rewrites the table. `DEFAULT now()` is fine. |
| Add NOT NULL | `ADD CONSTRAINT c CHECK (col IS NOT NULL) NOT VALID`, then `VALIDATE CONSTRAINT c` in a separate migration, then `SET NOT NULL` (PG 12+ skips the scan because the validated check proves it), then drop the check. Putting NOT VALID and VALIDATE in one transactional file holds the ACCESS EXCLUSIVE lock through the scan. |
| Add foreign key or CHECK | `NOT VALID`, then `VALIDATE CONSTRAINT` in a later migration. Validation takes a weaker lock and allows writes. |
| Add unique constraint | `CREATE UNIQUE INDEX CONCURRENTLY`, then `ADD CONSTRAINT ... UNIQUE USING INDEX`. |
| Create index | `CREATE INDEX CONCURRENTLY`. It cannot run in a transaction: configure the runner for a non-transactional file and keep the statement alone. A failed build leaves an INVALID index with that name. Find it with `SELECT indexrelid::regclass FROM pg_index WHERE NOT indisvalid`, drop it with `DROP INDEX CONCURRENTLY`, build again. `IF NOT EXISTS` would skip the broken one. |
| Drop index | `DROP INDEX CONCURRENTLY`, non-transactional. |
| Change type | Most changes rewrite the table (int to bigint, text to uuid). Use expand/contract. Widening `varchar(n)` or `varchar` to `text` is metadata only. |
| Add enum value | `ALTER TYPE ... ADD VALUE` works in a transaction on PG 12+, but the value is unusable until commit. Removing a value is not supported: use a lookup table or a CHECK. |
| Partitioned table | `CONCURRENTLY` is not supported on the parent. Build on each partition, then create the parent index and attach. |

Runner switches for a non-transactional file (verify against the installed version): node-pg-migrate `pgm.noTransaction()`, Knex `exports.config = { transaction: false }`, Flyway `executeInTransaction=false`, goose `-- +goose NO TRANSACTION`, dbmate `-- migrate:up transaction:false`, Alembic `op.get_context().autocommit_block()`, Django `atomic = False`, Rails `disable_ddl_transaction!`. Prisma has no switch: edit the generated SQL by hand and run it outside `migrate`.

## Backfills

Run the backfill as a separate job after the expand deploy, never as one statement inside the deploy step.

- **Walk by primary key range, not offset and not "rows still empty".** A row whose source is NULL stays empty and is picked up again forever. Remember the last id and move forward.
- **Batch 1,000 to 10,000 rows, one transaction per batch.** One UPDATE over millions of rows holds row locks until it ends, bloats the table with dead tuples and floods replication.
- **Pause on pressure.** Sleep between batches; stop when replica lag, WAL growth or lock waits cross the budget the owner gave you.
- **Advance the checkpoint only after a batch commits,** so a retry cannot skip or double-apply a range. Use idempotent predicates (`SET new = f(old) WHERE new IS NULL AND id BETWEEN $1 AND $2`) so the job never overwrites values written by the new version in the meantime.
- **Check completion, not just that the job ended:** count remaining NULLs, compare aggregates between old and new columns, sample rows. Report failed rows with their ids; do not skip them silently.
- **Do not disable a constraint to get a backfill through.** Resolve the data that violates it.

## Tightening later

Enforce NOT NULL, unique and foreign keys only after the backfill is verified and no old version can write violating rows. A uniqueness constraint over existing data first needs a collision query (`GROUP BY ... HAVING count(*) > 1`) and an owner decision on duplicates, never a silent delete.

## Down migrations and history

- A down migration reverses structure, not data. After a contract step it recreates the column empty, which is why the drop waits for its own deploy. Back up or copy the data first if a rollback might need it.
- Never edit a migration that another environment has run; write a new one.
- Before calling it done, run up, down, up on a scratch database.
- After an interrupted run, inspect the schema and the migration history before rerunning. A hand-edited history row proves nothing about the schema.

## MySQL and SQLite

- **MySQL:** DDL commits implicitly and cannot roll back, so a half-applied multi-statement migration needs manual cleanup. Use `ALGORITHM=INSTANT` or `INPLACE, LOCK=NONE` where the version allows (check the docs for the exact statement), and gh-ost or pt-online-schema-change for the rest. There is no `CONCURRENTLY`; metadata locks queue like Postgres ACCESS EXCLUSIVE, so keep transactions short.
- **SQLite:** DDL is transactional. `RENAME COLUMN` (3.25) and `DROP COLUMN` (3.35) exist but other changes need the create-new-table, copy, drop, rename sequence, with `PRAGMA foreign_keys` off during it. A tiny table does not make this safe if several processes share the file during a deploy.
