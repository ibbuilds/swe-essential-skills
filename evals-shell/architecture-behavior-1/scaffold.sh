#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test docs
cat > package.json <<'J'
{ "name": "shopfront-admin", "private": true, "scripts": { "test": "node --test" } }
J
cat > README.md <<'J'
# Shopfront admin

Internal admin API for a small online shop.

- Hosting: one 2 vCPU VM, one Node process, one Postgres database (dev and tests use SQLite through `src/db.js`). No other infrastructure.
- Team: two engineers, no on-call, nobody to run extra services.
- Data: about 400 products and 20,000 orders in the last quarter, roughly doubling every year.
- Support edits and refunds orders for up to 30 days after they are placed.
- Schema changes: edit `src/schema.sql` (idempotent statements, run by `db.migrate()`).
- Tests: `npm test`.
J
cat > src/schema.sql <<'J'
CREATE TABLE IF NOT EXISTS products (id INTEGER PRIMARY KEY, name TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS orders (
  id INTEGER PRIMARY KEY,
  product_id INTEGER NOT NULL REFERENCES products(id),
  qty INTEGER NOT NULL,
  unit_cents INTEGER NOT NULL,
  refunded_cents INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'paid',
  created_at TEXT NOT NULL
);
J
cat > src/db.js <<'J'
// Async database client shaped like node-postgres (`pg`). Production runs Postgres;
// dev and tests run SQLite, so stick to SQL both understand.
// Each call is a network round trip in production (about 3 ms here, to match staging).
const fs = require('node:fs');
const path = require('node:path');
const { DatabaseSync } = require('node:sqlite');

const raw = new DatabaseSync(process.env.DB_PATH || ':memory:');
const stats = { queries: 0 };
const roundTrip = () => new Promise((r) => setTimeout(r, 3));

async function query(sql, params = []) {
  await roundTrip();
  stats.queries += 1;
  const stmt = raw.prepare(sql);
  if (/^\s*(select|with)\b/i.test(sql) || /\breturning\b/i.test(sql)) {
    const rows = stmt.all(...params);
    return { rows, rowCount: rows.length };
  }
  const r = stmt.run(...params);
  return { rows: [], rowCount: Number(r.changes) };
}

function migrate() {
  raw.exec(fs.readFileSync(path.join(__dirname, 'schema.sql'), 'utf8'));
}

module.exports = { query, migrate, stats };
J
cat > src/reports.js <<'J'
const db = require('./db');

// Revenue per product for orders placed in [from, to). Cancelled orders do not count.
// Revenue is qty * unit price minus refunds. Every product is listed, sold or not.
async function revenueByProduct({ from, to }) {
  const products = (await db.query('SELECT id, name FROM products ORDER BY id')).rows;
  const out = [];
  for (const p of products) {
    const { rows } = await db.query(
      "SELECT qty, unit_cents, refunded_cents FROM orders WHERE product_id = ? AND status <> 'cancelled' AND created_at >= ? AND created_at < ?",
      [p.id, from, to],
    );
    let units = 0;
    let revenueCents = 0;
    for (const o of rows) {
      units += o.qty;
      revenueCents += o.qty * o.unit_cents - o.refunded_cents;
    }
    out.push({ productId: p.id, name: p.name, units, revenueCents });
  }
  out.sort((a, b) => b.revenueCents - a.revenueCents || a.productId - b.productId);
  return out;
}

module.exports = { revenueByProduct };
J
cat > test/reports.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const db = require('../src/db');
const { revenueByProduct } = require('../src/reports');
db.migrate();
test('ranks products by revenue after refunds', async () => {
  await db.query("INSERT INTO products (id, name) VALUES (1, 'Mug'), (2, 'Poster')");
  await db.query("INSERT INTO orders (product_id, qty, unit_cents, refunded_cents, created_at) VALUES (1, 2, 1000, 500, '2026-03-02 10:00:00'), (2, 1, 3000, 0, '2026-03-03 11:00:00')");
  const rows = await revenueByProduct({ from: '2026-03-01', to: '2026-04-01' });
  assert.deepStrictEqual(rows.map((r) => [r.name, r.units, r.revenueCents]), [['Poster', 1, 3000], ['Mug', 2, 1500]]);
});
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: revenue report"
