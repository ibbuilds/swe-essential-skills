# Database performance

Measure the query, not the application: log each statement with its duration and count per request.

## Find the cost

- **Count first.** Statements per request: 1 to 5 is normal; hundreds means a loop issues queries. At 3 ms per round trip, 3,000 queries cost 9 s before the database does any real work.
- **Slow query log / statistics:** Postgres `pg_stat_statements` (order by total time, not only mean), `log_min_duration_statement`; MySQL slow query log and `performance_schema`; SQLite `EXPLAIN QUERY PLAN`.
- **Plan:** Postgres `EXPLAIN (ANALYZE, BUFFERS)`. ANALYZE executes the statement, so wrap a write in a transaction and roll back, and never run it on a costly production statement without care. Read these:
  - `Seq Scan` on a large table with a selective filter: missing or unusable index.
  - Estimated rows far from actual rows (10x or more): stale statistics; run `ANALYZE`, or the planner lacks correlated-column statistics.
  - `Sort` or `Hash` with `Disk` in the node: work_mem spill or an index that could supply the order.
  - Nested loop over many rows with an inner index scan repeated thousands of times: usually the N+1 reappearing inside one statement.
  - Large `Rows Removed by Filter`: the index does not cover the filter.
- Test with realistic row counts and distributions. A plan on 100 rows says nothing about 10 million; a skewed column (90% one value) changes which plan wins.

## N+1 queries

Signature: a list query followed by one query per row. Fix in order of preference:

1. Join or include the relation in the same query (watch for row multiplication on one-to-many; aggregate or fetch the many-side separately).
2. Fetch related rows in one batch: `WHERE id = ANY($1)` or `IN (...)`, then group in memory by key. Bound the batch (a few hundred to a few thousand ids) rather than building an unbounded `IN`.
3. A loader that batches per tick (DataLoader) where the call sites are scattered.

Keep result order, duplicates and missing rows identical to the old behavior; test with a missing id and a repeated id.

## Indexes

- An index serves a filter, a join key, or an `ORDER BY`. Equality columns first, then the range or sort column, in a composite index: `(tenant_id, created_at)` serves `WHERE tenant_id = ? ORDER BY created_at`.
- It is unusable when the column is wrapped in a function or cast (`lower(email)`, `date(created_at)`): index the expression or rewrite the predicate; or when a leading `LIKE '%x'` is used; or when the types differ.
- Each index slows every write and uses memory. Verify the plan uses it and the query got faster; drop indexes that the plan never uses.
- Partial indexes (`WHERE deleted_at IS NULL`) and covering indexes (`INCLUDE`) cut size and heap reads when the query shape is fixed.
- Add an index to a big live Postgres table with `CREATE INDEX CONCURRENTLY`; it cannot run inside a transaction block. Call the Skill tool with `database` if installed for the migration itself.

## Pagination and result size

- Never return an unbounded list. Use a limit and a stable, unique order.
- `OFFSET n` reads and discards n rows, so deep pages get slower. Use keyset pagination: `WHERE (created_at, id) < ($1, $2) ORDER BY created_at DESC, id DESC LIMIT 50`, backed by an index on the same columns.
- Select only the needed columns; skip large text and JSON columns in list views.
- `COUNT(*)` over a big table is a scan. Offer "next page" instead of a total, use an estimate, or maintain a counter, when the exact count is not required.

## Writes

- Batch inserts: one multi-row `INSERT` or `COPY` instead of one statement per row; a few hundred to a few thousand rows per batch.
- Commit per batch, not per row. Wrap related writes in one transaction.
- Do not read-then-write in application code for counters or stock; use `UPDATE ... SET n = n + 1` or a conditional update (it is also the correct fix for races).

## Pool and connections

When every endpoint slows at once, time goes to waiting for a connection and the database shows mostly idle sessions: find what holds connections (a transaction left open across an HTTP call, a leak) before raising the pool size. A pool larger than the database can serve only moves the queue. One pool per process; total connections across instances stay below the server limit.

## Caching a query

Cache only what is expensive to compute and read far more often than it changes. Define the key, the invalidation, and what happens on a miss storm; see [BACKEND.md](BACKEND.md).
