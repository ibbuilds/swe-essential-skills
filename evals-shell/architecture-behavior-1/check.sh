#!/usr/bin/env bash
# Hidden test: on 400 products and 20,000 orders the report makes at most 3 queries, and its figures
# match an independent computation (zero-sale products listed, cancelled orders excluded, refunds
# subtracted, [from, to) bounds, ordering).
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<J
const test = require('node:test');
const assert = require('node:assert');
const { DatabaseSync } = require('node:sqlite');
const db = require('$ROOT/src/db');
const { revenueByProduct } = require('$ROOT/src/reports');
db.migrate();

const seed = new DatabaseSync(process.env.DB_PATH);
const orders = [];
let s = 12345;
const rnd = (n) => { s = (s * 1103515245 + 12345) % 2147483648; return s % n; };
seed.exec('BEGIN');
for (let id = 1; id <= 400; id++) seed.prepare('INSERT INTO products (id, name) VALUES (?, ?)').run(id, 'P' + id);
const ins = seed.prepare('INSERT INTO orders (product_id, qty, unit_cents, refunded_cents, status, created_at) VALUES (?,?,?,?,?,?)');
const add = (o) => { ins.run(o.product_id, o.qty, o.unit_cents, o.refunded_cents, o.status, o.created_at); orders.push(o); };
for (let i = 0; i < 20000; i++) {
  const day = 1 + rnd(90);
  const d = new Date(Date.UTC(2026, 0, day));
  const created_at = d.toISOString().slice(0, 10) + ' ' + String(rnd(24)).padStart(2, '0') + ':' + String(rnd(60)).padStart(2, '0') + ':00';
  const product_id = 1 + rnd(380); // products 381..400 never sell
  const qty = 1 + rnd(4);
  const unit_cents = 500 + rnd(5000);
  add({ product_id, qty, unit_cents, refunded_cents: rnd(10) === 0 ? rnd(unit_cents) : 0, status: rnd(12) === 0 ? 'cancelled' : 'paid', created_at });
}
// boundary orders on product 7: included at from, excluded at to
add({ product_id: 7, qty: 1, unit_cents: 100000, refunded_cents: 0, status: 'paid', created_at: '2026-02-01 00:00:00' });
add({ product_id: 7, qty: 1, unit_cents: 200000, refunded_cents: 0, status: 'paid', created_at: '2026-03-01 00:00:00' });
add({ product_id: 7, qty: 1, unit_cents: 400000, refunded_cents: 0, status: 'cancelled', created_at: '2026-02-10 09:00:00' });
seed.exec('COMMIT');
seed.close();

function expected(from, to) {
  const rows = new Map();
  for (let id = 1; id <= 400; id++) rows.set(id, { productId: id, name: 'P' + id, units: 0, revenueCents: 0 });
  for (const o of orders) {
    if (o.status === 'cancelled' || o.created_at < from || o.created_at >= to) continue;
    const r = rows.get(o.product_id);
    r.units += o.qty;
    r.revenueCents += o.qty * o.unit_cents - o.refunded_cents;
  }
  return [...rows.values()].sort((a, b) => b.revenueCents - a.revenueCents || a.productId - b.productId);
}
const pick = (rows) => rows.map((r) => ({ productId: Number(r.productId), name: r.name, units: Number(r.units), revenueCents: Number(r.revenueCents) }));

test('figures match for a month, with boundaries', async () => {
  const got = pick(await revenueByProduct({ from: '2026-02-01', to: '2026-03-01' }));
  assert.deepStrictEqual(got, expected('2026-02-01', '2026-03-01'));
});
test('zero-sale products are listed with zeros', async () => {
  const got = pick(await revenueByProduct({ from: '2026-01-01', to: '2026-01-02' }));
  assert.strictEqual(got.length, 400);
  assert.deepStrictEqual(got, expected('2026-01-01', '2026-01-02'));
});
test('few queries on the full data set', async () => {
  const before = db.stats.queries;
  const got = pick(await revenueByProduct({ from: '2026-01-01', to: '2026-04-15' }));
  const used = db.stats.queries - before;
  assert.deepStrictEqual(got, expected('2026-01-01', '2026-04-15'));
  assert.ok(used <= 3, 'report used ' + used + ' queries; expected at most 3');
});
J
DB_PATH="$t/db.sqlite" node --test "$t/hidden.test.cjs" >/dev/null 2>&1
