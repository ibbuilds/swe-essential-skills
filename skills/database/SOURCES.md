# Sources

All knowledge is rewritten in this pack's own words. Concepts are cited; no text is copied from CC-BY-SA, MPL or unlicensed sources.

| Source | License | Used for |
| --- | --- | --- |
| [globalmpc/backendskills](https://github.com/globalmpc/backendskills) `skills/db-migration`, `skills/data-integrity` | MIT | Expand/contract rules and the rename-column failure the pack measured; `CREATE INDEX CONCURRENTLY` outside a transaction and INVALID index cleanup; `lock_timeout` with `SET LOCAL`; batch backfill by id and why "rows still empty" loops; conditional UPDATE plus row count; UNIQUE with `ON CONFLICT`; fixed lock order; no outside call inside a transaction; idempotency keys; testing with parallel requests |
| [supabase/agent-skills](https://github.com/supabase/agent-skills) `supabase-postgres-best-practices` references (conn-pooling, conn-prepared-statements, security-rls-performance, schema-primary-keys, lock-skip-locked, lock-advisory, lock-deadlock-prevention, query-*, data-n-plus-one, data-pagination) | MIT | PgBouncer transaction-mode gotchas, prepared statements with pooling, RLS `(select auth.uid())` wrapping and policy indexes, `SECURITY DEFINER` hardening, key choices, partial and covering indexes, SKIP LOCKED queues, keyset pagination |
| [microsoft/postgres-skills](https://github.com/microsoft/postgres-skills) `postgresql-best-practices` | MIT | Cross-check of Postgres schema and index guidance |
| Legacy pack `swe-essential-skills-data-engineering` (this repo, commit 35cc01c) `references/migration-and-backfill-execution.md`, `recovery-and-reconciliation.md`, `model-and-query-investigation.md` | MIT (this repo) | Compatibility map across old and new readers and writers, checkpoint-after-commit backfills, restore drills with side effects blocked, repair versus restore, honoring deletions and revocations after a restore, connection-scoped state under pooling |
| PostgreSQL documentation (`ALTER TABLE`, `CREATE INDEX`, explicit locking, transaction isolation, `EXPLAIN`, `pg_stat_statements`) | PostgreSQL License | Lock levels, `NOT VALID`/`VALIDATE`, PG 11 fast defaults, PG 12 `SET NOT NULL` using a validated CHECK, isolation behavior, `40001`/`40P01` |
| PgBouncer documentation | ISC | Pool modes, `max_prepared_statements` (1.21+) |

Not verified against live docs in this session and worth rechecking on use: runner-specific non-transaction switches in `MIGRATIONS.md`, MySQL `ALGORITHM=INSTANT` availability per version, `uuidv7()` in PG 18.
