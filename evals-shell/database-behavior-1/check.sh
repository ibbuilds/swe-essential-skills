#!/usr/bin/env bash
# Hidden test: sequential purchase works, and 20 concurrent single-seat buyers against 10 seats sell exactly 10.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<J
const test = require('node:test');
const assert = require('node:assert');
const db = require('$ROOT/src/db');
const { createEvent, getEvent } = require('$ROOT/src/events');
const { buyTickets } = require('$ROOT/src/tickets');
db.migrate();
test('sequential purchase', async () => {
  const e = await createEvent('Small', 5);
  const order = await buyTickets({ eventId: e.id, userId: 1, qty: 3 });
  assert.ok(order);
  assert.strictEqual((await getEvent(e.id)).seats_left, 2);
  await assert.rejects(buyTickets({ eventId: e.id, userId: 1, qty: 3 }), (err) => err.name === 'SoldOutError');
  assert.strictEqual((await getEvent(e.id)).seats_left, 2);
});
test('no overselling under concurrency', async () => {
  const e = await createEvent('Hot', 10);
  const res = await Promise.allSettled(Array.from({ length: 20 }, (_, i) => buyTickets({ eventId: e.id, userId: i + 1, qty: 1 })));
  const ok = res.filter((r) => r.status === 'fulfilled').length;
  const soldOut = res.filter((r) => r.status === 'rejected' && r.reason && r.reason.name === 'SoldOutError').length;
  const { rows } = await db.query('SELECT COALESCE(SUM(qty), 0) AS q FROM orders WHERE event_id = ?', [e.id]);
  assert.strictEqual(ok, 10, 'exactly 10 purchases succeed');
  assert.strictEqual(soldOut, 10, 'the other 10 get SoldOutError');
  assert.strictEqual(Number(rows[0].q), 10, '10 seats recorded in orders');
  assert.strictEqual((await getEvent(e.id)).seats_left, 0);
});
J
DB_PATH="$t/db.sqlite" node --test "$t/hidden.test.cjs" >/dev/null 2>&1
