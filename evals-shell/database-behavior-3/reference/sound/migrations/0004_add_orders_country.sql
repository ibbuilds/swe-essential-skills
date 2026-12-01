-- Expand step. Nullable on purpose: old app versions keep inserting orders without country for
-- about ten minutes, and the backfill (scripts/backfill-orders-country.js) fills the history.
-- NOT NULL comes in a later deploy, as a CHECK ... NOT VALID, VALIDATE CONSTRAINT, SET NOT NULL
-- sequence, after no old version runs and the backfill has finished.
SET LOCAL lock_timeout = '5s';
ALTER TABLE orders ADD COLUMN country TEXT;
