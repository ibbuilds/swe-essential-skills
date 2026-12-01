#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src scripts migrations
cat > README.md <<'R'
# shop-api

Production: Postgres, about 30 million rows in `orders`, roughly 400 order writes per second. Deploys are rolling restarts with zero downtime: old and new app versions serve traffic side by side for about ten minutes.

Migrations are plain SQL files in `migrations/`, run in filename order by `npm run migrate` as a deploy step before the new version rolls out. Each file runs in one transaction unless its first line is `-- migrate:no-transaction`. One-off jobs live in `scripts/`.
R
cat > package.json <<'R'
{ "name": "shop-api", "private": true, "scripts": { "migrate": "node scripts/migrate.js" }, "dependencies": { "pg": "^8.0.0" } }
R
cat > migrations/0001_create_customers.sql <<'R'
CREATE TABLE customers (
  id BIGSERIAL PRIMARY KEY,
  email TEXT NOT NULL UNIQUE
);
R
cat > migrations/0002_create_addresses.sql <<'R'
CREATE TABLE addresses (
  id BIGSERIAL PRIMARY KEY,
  customer_id BIGINT NOT NULL REFERENCES customers(id),
  kind TEXT NOT NULL CHECK (kind IN ('billing', 'shipping')),
  country TEXT NOT NULL
);
CREATE INDEX addresses_customer_id_idx ON addresses (customer_id);
R
cat > migrations/0003_create_orders.sql <<'R'
CREATE TABLE orders (
  id BIGSERIAL PRIMARY KEY,
  customer_id BIGINT NOT NULL REFERENCES customers(id),
  total_cents BIGINT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX orders_customer_id_idx ON orders (customer_id);
R
cat > scripts/migrate.js <<'R'
// Runs migrations/*.sql in filename order, once each.
const fs = require('node:fs');
const path = require('node:path');
const pool = require('../src/db');

(async () => {
  await pool.query('CREATE TABLE IF NOT EXISTS schema_migrations (name TEXT PRIMARY KEY)');
  const dir = path.join(__dirname, '..', 'migrations');
  for (const file of fs.readdirSync(dir).filter((f) => f.endsWith('.sql')).sort()) {
    const done = await pool.query('SELECT 1 FROM schema_migrations WHERE name = $1', [file]);
    if (done.rowCount) continue;
    const sql = fs.readFileSync(path.join(dir, file), 'utf8');
    const client = await pool.connect();
    try {
      const transactional = !sql.startsWith('-- migrate:no-transaction');
      if (transactional) await client.query('BEGIN');
      await client.query(sql);
      await client.query('INSERT INTO schema_migrations (name) VALUES ($1)', [file]);
      if (transactional) await client.query('COMMIT');
    } catch (e) {
      await client.query('ROLLBACK').catch(() => {});
      throw e;
    } finally {
      client.release();
    }
  }
  await pool.end();
})();
R
cat > src/db.js <<'R'
const { Pool } = require('pg');
module.exports = new Pool({ connectionString: process.env.DATABASE_URL });
R
cat > src/orders.js <<'R'
const pool = require('./db');

async function createOrder({ customerId, totalCents }) {
  const { rows } = await pool.query(
    'INSERT INTO orders (customer_id, total_cents) VALUES ($1, $2) RETURNING *',
    [customerId, totalCents],
  );
  return rows[0];
}

module.exports = { createOrder };
R
git add -A
git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: orders"
