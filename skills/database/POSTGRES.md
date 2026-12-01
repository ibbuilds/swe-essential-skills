# Postgres schema, queries, pooling and RLS

## Schema

- **Constraints live in the database.** NOT NULL, UNIQUE, CHECK (`balance_cents >= 0`, `status IN (...)`) and foreign keys guard against other services, scripts and races. App validation is for friendly errors only.
- **Types:** `timestamptz` for instants, `bigint` identity (or `uuidv7()` on PG 18, or time-ordered UUIDs) for keys, `numeric` or integer minor units for money, `text` over `varchar(n)`. Random UUIDv4 primary keys scatter inserts across the index and cost write performance on big tables. Never `float` for money.
- **Foreign keys need an index on the referencing column.** Postgres does not create one. Without it a parent delete or update scans the child table and joins are slow.
- **Choose ON DELETE on purpose:** `RESTRICT` by default, `CASCADE` only for owned children, `SET NULL` for optional links.
- **Soft delete** means every unique index and every query needs `WHERE deleted_at IS NULL`: `CREATE UNIQUE INDEX ... WHERE deleted_at IS NULL`.
- **jsonb** is for opaque payloads. Data you filter, join or constrain belongs in columns.
- **Enums** are hard to remove values from. A lookup table or a CHECK is easier to change under rolling deploys.
- Unquoted identifiers fold to lower case: use `snake_case` and avoid quoted mixed case.

## Indexes

- **Composite order:** equality columns first, then the range or sort column. `(tenant_id, created_at)` serves `WHERE tenant_id = $1 ORDER BY created_at`. An index on `(a, b)` does not help a filter on `b` alone.
- **Partial indexes** (`WHERE status = 'pending'`) shrink an index for a hot subset. The query's predicate must imply the index predicate.
- **Covering:** `INCLUDE (col)` enables index-only scans for a hot read.
- **Types:** B-tree by default; GIN for jsonb containment, arrays and full-text; BRIN for huge append-only tables ordered by time; expression index when the query uses the same expression (`lower(email)`).
- **What defeats an index:** a function on the column (`WHERE date(created_at) = ...`), an implicit cast, a leading-wildcard `LIKE '%x'`, `LIKE 'x%'` under a non-C collation without `text_pattern_ops`, `OR` across different columns.
- Each index slows every write and costs memory. Drop unused ones: check `pg_stat_user_indexes.idx_scan` over a full business cycle.

## Reading a plan

`EXPLAIN (ANALYZE, BUFFERS) <query>` on data the size of production. A small table gets a sequential scan from the planner for good reason, so a plan on dev data proves nothing. `EXPLAIN ANALYZE` executes writes: wrap them in `BEGIN; ... ROLLBACK;`.

Read for:
- Estimated rows far from actual rows: run `ANALYZE` on the table or raise the statistics target for that column.
- `Seq Scan` on a large table with `Rows Removed by Filter` in the millions: a missing or unusable index.
- `Nested Loop` with a large `loops` count over an unindexed inner side.
- `Sort Method: external merge Disk`: sorting spilled; add an index that gives the order or raise `work_mem` for that query.
- High `Buffers: read` against `hit`: working set larger than cache.

Find the queries worth tuning with `pg_stat_statements` (order by `total_exec_time`), not by guessing. Keep a before and after number for each change.

## Query shape

- **N+1:** queries per request grow with rows returned. Detect it by counting queries in a test or the log for 1 and for 50 results. Fix with `WHERE id = ANY($1)`, a join, or `LEFT JOIN LATERAL`. Joining two child collections in one query multiplies rows: fetch each separately.
- **Pagination:** `OFFSET n` reads and discards n rows. Use keyset pagination (`WHERE (created_at, id) < ($1, $2) ORDER BY created_at DESC, id DESC LIMIT 50`) with a matching composite index.
- **Writes in bulk:** multi-row `INSERT`, `INSERT ... SELECT unnest($1::int[], ...)` or `COPY`, never a loop of single inserts across the network.
- **`NOT IN (subquery)`** returns nothing when the subquery has a NULL: use `NOT EXISTS`.
- `SELECT *` over wide rows with jsonb or text defeats index-only scans and inflates transfer: list the columns.
- `count(*)` over a big table is a scan. Use an estimate, a maintained counter or a bounded `LIMIT` when an exact number is not required.
- `SELECT` then `UPDATE` in application code is a race: see [CONCURRENCY.md](CONCURRENCY.md).

## Connection pooling

Total connections = instances × pool size, and it must stay under `max_connections` minus a reserve for migrations and admins. Each connection costs memory; a small pool with a queue outperforms hundreds of idle connections. Serverless and edge functions need the provider's pooler URL, not the direct one.

**PgBouncer transaction mode** returns the server connection after each transaction, so anything bound to the session breaks or leaks onto another client:
- `SET` outside a transaction: use `SET LOCAL` or `set_config(name, value, true)` inside one.
- Session advisory locks (`pg_advisory_lock`): use `pg_advisory_xact_lock`.
- `LISTEN/NOTIFY`, temp tables, `WITH HOLD` cursors, session-level `search_path`.
- Named prepared statements: turn off driver-side preparation (`prepare: false` in postgres.js, `statement_cache_size=0` in asyncpg, `prepareThreshold=0` in JDBC) or use PgBouncer 1.21+ with `max_prepared_statements`. Errors like `prepared statement "s1" does not exist` mean this.
- Run migrations over a direct or session-mode connection: migration tools take session advisory locks, and `CONCURRENTLY` builds are long.

Set `idle_in_transaction_session_timeout` (e.g. 60 s) so a crashed client does not hold locks and block vacuum. Set `statement_timeout` per role for web traffic.

## Row-level security (Supabase and similar)

- **Enable RLS on every table in an exposed schema.** Without it, the API role can read and write everything. A table with RLS enabled and no policy returns no rows.
- Write one policy per operation and role. `USING` filters existing rows; `WITH CHECK` validates new or changed rows. An UPDATE also needs a SELECT policy to find the row.
- **Wrap auth functions in a subquery:** `USING ((select auth.uid()) = user_id)`. Bare `auth.uid()` runs per row; the wrapped form is evaluated once. Index every column a policy filters on.
- The service-role key and any `BYPASSRLS` role skip all policies. Keep that key on the server only.
- Views bypass RLS by running as their owner unless created `WITH (security_invoker = true)` (PG 15+).
- `SECURITY DEFINER` functions bypass RLS. Put them in a non-exposed schema, set `search_path = ''`, check `auth.uid()` inside, and `REVOKE EXECUTE` from roles that should not call them.
- Test policies as each role: `SET LOCAL ROLE authenticated; SELECT set_config('request.jwt.claims', '{"sub":"<uuid>"}', true);` and check that user A cannot read, update or delete user B's rows.

## MySQL and SQLite

- **MySQL:** default `utf8mb4` and a case-insensitive collation make `UNIQUE` on email case-insensitive; check it. InnoDB indexes the foreign key column automatically. There are no partial indexes (use a functional index or a generated column); `EXPLAIN ANALYZE` exists from 8.0.18.
- **SQLite:** type affinity is loose (a TEXT value can land in an INTEGER column unless the table is `STRICT`); foreign keys are off until `PRAGMA foreign_keys = ON` per connection; enable WAL for concurrent readers.
