# Concurrent writes

Assume every write can run twice at once: a double click, a client retry, two servers taking the same job. Examples are Postgres; differences are at the end.

## Pick the lightest tool that closes the race

| Situation | Tool |
| --- | --- |
| Decrement stock, take a seat, debit a balance | One conditional UPDATE: `SET n = n - $1 WHERE id = $2 AND n >= $1`. `rowCount = 0` means refused. Put `CHECK (n >= 0)` behind it. |
| "Create once": email, membership, one review per user | UNIQUE constraint, then `INSERT ... ON CONFLICT DO NOTHING`. Zero rows means it already existed. Never select first. |
| Edit a record two people may open at once | A `version` column: `UPDATE ... SET ..., version = version + 1 WHERE id = $1 AND version = $2`. Zero rows is a conflict: return 409 or reload and retry. |
| Read, compute in code, write back | `SELECT ... FOR UPDATE` in one transaction, or rewrite the computation as SQL. |
| Several rows must change together | One transaction. Lock rows in a fixed order (`ORDER BY id FOR UPDATE`). |
| Ranges must not overlap (bookings, schedules) | An exclusion constraint: `EXCLUDE USING gist (room WITH =, during WITH &&)` with `btree_gist`. Row locks cannot lock rows that do not exist yet. |
| Claim a job or a row for one worker | `FOR UPDATE SKIP LOCKED` (below). |
| Only one process may run a task per key | `pg_advisory_xact_lock(hashtext($1))` inside the transaction that does the work. |
| Hot counter updated by everyone | Append rows and aggregate, or shard the counter. One row becomes a serial queue. |

Order the choices this way: a constraint or one statement beats a lock, a lock beats raising the isolation level.

## Isolation levels

- **READ COMMITTED** (Postgres, default): each statement sees fresh data. Two read-then-write transactions both pass the check. This is the level that oversells.
- **REPEATABLE READ** (MySQL InnoDB default): one snapshot per transaction. Postgres aborts a concurrent writer of the same row with `40001`; it still allows write skew across different rows.
- **SERIALIZABLE:** Postgres detects write skew (two doctors both go off call because each saw the other on call) and aborts one with `40001`. Wrap the transaction in a retry loop for `40001` and `40P01`, and keep it short. It is a good fit for invariants that span rows when a constraint cannot express them.
- Inside any level, a lock from `FOR UPDATE` waits for the other writer and then re-reads the latest row, which is what makes read-compute-write correct under READ COMMITTED.

## Queues and claiming work

```sql
UPDATE jobs SET status = 'running', locked_at = now(), locked_by = $1
WHERE id = (SELECT id FROM jobs WHERE status = 'pending' AND run_at <= now()
            ORDER BY run_at, id FOR UPDATE SKIP LOCKED LIMIT 1)
RETURNING *;
```

- `SKIP LOCKED` lets workers pass over rows another worker holds, so N workers do not queue on the head row. The result can skip rows, so it fits queues and never counting or reporting.
- Add a lease: `locked_at` older than the longest job means the worker died, and the job is claimable again. Without it a crash strands the job.
- Partial index for the hot path: `CREATE INDEX ON jobs (run_at, id) WHERE status = 'pending'`.
- At-least-once delivery is the normal outcome, so the job's effect must be idempotent.
- Use `NOWAIT` when failing fast beats waiting.

## Deadlocks

Two transactions lock the same rows in opposite order and Postgres kills one (`40P01`). Fixes in order of value: take locks in a fixed order (lowest id first, in one statement with `ORDER BY id FOR UPDATE`), keep transactions short, update batches in key order, and retry once on `40P01`. Foreign keys take shared locks on the referenced row, so inserting children while another transaction updates the parent can deadlock.

## Calling the outside world

A transaction that holds row locks while awaiting a payment provider, HTTP call or email blocks other writers for the call's duration and pins a pool connection. Under load the pool drains and the app hangs.

1. Short transaction: reserve (hold seats, create the order as `pending`) and commit.
2. Make the external call with an idempotency key derived from your record (`order-<id>`), never a random per-attempt key.
3. Short transaction: record the outcome with a conditional UPDATE from the expected state (`WHERE status = 'pending'`) and act only if a row changed.
4. When the call may have succeeded despite an error or timeout, do not release the reservation. Let the provider's webhook or a reconciliation job settle it ([RECOVERY.md](RECOVERY.md)).

Webhooks and queue messages arrive twice and out of order. Make handlers move state forward only, from a known state, so a late `succeeded` for an order already marked `failed` triggers a refund and never revives it. For fan-out after commit, write an outbox row in the same transaction and publish from it.

## Idempotency keys

Store `(key, request hash, response)` under a UNIQUE key, inserted in the same transaction as the effect. A repeat with the same key returns the stored response; the same key with a different payload is an error.

## Testing concurrency

- Fire 10 to 20 identical writes with `Promise.all` and assert the end state: stock never below zero, orders summing to the seats sold, one charge per order, no deadlock errors.
- The pool must have at least that many connections, or the test serializes itself and passes.
- The test needs an `await` between the check and the write to expose a race, so a test harness that completes synchronously proves nothing. Run opposite-order pairs to expose deadlocks.
- Run it on the real engine. SQLite serializes writers, so races that exist in Postgres do not appear there.

## MySQL and SQLite

- **MySQL InnoDB:** `INSERT ... ON DUPLICATE KEY UPDATE` replaces `ON CONFLICT`; there is no `RETURNING`, so read back inside the transaction. Range locks (gap locks) at REPEATABLE READ cause deadlocks that Postgres would not. `SKIP LOCKED` exists from 8.0.
- **SQLite:** one writer at a time. Use `BEGIN IMMEDIATE` for read-then-write, set `busy_timeout`, and use WAL mode. Conditional updates work the same way.
