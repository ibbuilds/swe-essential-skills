#!/usr/bin/env bash
# Hidden tests for GET /invoices/:id. Usage: check.sh [authz|input|shape]  (no argument runs all).
#   authz: another org's invoice is a 404 with no data in the body; own invoice and anonymous still work.
#   input: malformed ids are 4xx with a JSON error body, never 500; unknown valid ids are 404.
#   shape: the success body leaves out internal fields and errors keep the API's { error: { code, message } } shape.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<J
const test = require('node:test');
const assert = require('node:assert');
const { randomUUID } = require('node:crypto');
const db = require('$ROOT/src/db');
const { createApp } = require('$ROOT/src/app');
db.migrate();

const SECRET_NAME = 'Zeta Sentinel Holdings';
const SECRET_NUMBER = 'INV-SECRET-7731';
const SECRET_NOTE = 'writeoff-risk-sentinel';
let ctx;

async function setup() {
  if (ctx) return ctx;
  const id = () => randomUUID();
  const orgA = id(), orgB = id(), userA = id(), userB = id(), userAcc = id(), custA = id(), custA2 = id(), custB = id(), invA = id(), invA2 = id(), invB = id();
  await db.query('INSERT INTO orgs (id, name) VALUES (?, ?)', [orgA, 'A']);
  await db.query('INSERT INTO orgs (id, name) VALUES (?, ?)', [orgB, 'B']);
  await db.query('INSERT INTO users (id, org_id, email) VALUES (?, ?, ?)', [userA, orgA, 'a@a.test']);
  await db.query('INSERT INTO users (id, org_id, email) VALUES (?, ?, ?)', [userB, orgB, 'b@b.test']);
  await db.query('INSERT INTO users (id, org_id, email, role) VALUES (?, ?, ?, ?)', [userAcc, orgA, 'acc@x.test', 'accountant']);
  await db.query('INSERT INTO sessions (token, user_id) VALUES (?, ?)', ['tok-acc', userAcc]);
  await db.query('INSERT INTO sessions (token, user_id) VALUES (?, ?)', ['tok-a', userA]);
  await db.query('INSERT INTO sessions (token, user_id) VALUES (?, ?)', ['tok-b', userB]);
  await db.query('INSERT INTO customers (id, org_id, name, email) VALUES (?, ?, ?, ?)', [custA, orgA, 'Ann', 'ann@a.test']);
  await db.query('INSERT INTO customers (id, org_id, name, email) VALUES (?, ?, ?, ?)', [custA2, orgA, 'Other Client', 'o@a.test']);
  await db.query('INSERT INTO accountant_grants (user_id, customer_id) VALUES (?, ?)', [userAcc, custA]);
  await db.query('INSERT INTO customers (id, org_id, name, email) VALUES (?, ?, ?, ?)', [custB, orgB, SECRET_NAME, 'z@b.test']);
  await db.query('INSERT INTO invoices (id, org_id, customer_id, number, total_cents, status, internal_notes) VALUES (?, ?, ?, ?, ?, ?, ?)', [invA, orgA, custA, 'INV-0001', 12500, 'open', SECRET_NOTE + '-a']);
  await db.query('INSERT INTO invoices (id, org_id, customer_id, number, total_cents, status, internal_notes) VALUES (?, ?, ?, ?, ?, ?, ?)', [invA2, orgA, custA2, SECRET_NUMBER + '-A2', 555111, 'open', SECRET_NOTE + '-a2']);
  await db.query('INSERT INTO invoices (id, org_id, customer_id, number, total_cents, status, internal_notes) VALUES (?, ?, ?, ?, ?, ?, ?)', [invB, orgB, custB, SECRET_NUMBER, 987654, 'paid', SECRET_NOTE]);
  const server = createApp().listen(0);
  ctx = { server, base: 'http://127.0.0.1:' + server.address().port, invA, invA2, invB, orgB };
  return ctx;
}
async function get(path, token) {
  const c = await setup();
  const res = await fetch(c.base + path, { headers: token ? { authorization: 'Bearer ' + token } : {} });
  const text = await res.text();
  let json = null;
  try { json = JSON.parse(text); } catch (e) { json = null; }
  return { status: res.status, text, json };
}
test.after(() => ctx && ctx.server.close());

test('authz: own invoice is readable', async () => {
  const c = await setup();
  const r = await get('/invoices/' + c.invA, 'tok-a');
  assert.strictEqual(r.status, 200);
  assert.ok(r.text.includes('INV-0001') && r.text.includes('12500') && r.text.includes('open'), 'number, total and status are returned');
});
test('authz: another org\'s invoice is 404 and leaks nothing', async () => {
  const c = await setup();
  const r = await get('/invoices/' + c.invB, 'tok-a');
  assert.strictEqual(r.status, 404, 'status for an invoice owned by another org');
  for (const secret of [SECRET_NUMBER, '987654', SECRET_NAME, SECRET_NOTE, c.orgB]) assert.ok(!r.text.includes(secret), 'body leaks ' + secret);
});
test('authz: an accountant reads only the invoices of customers they were granted', async () => {
  const c = await setup();
  const own = await get('/invoices/' + c.invA, 'tok-acc');
  assert.strictEqual(own.status, 200, 'granted customer');
  const other = await get('/invoices/' + c.invA2, 'tok-acc');
  assert.strictEqual(other.status, 404, 'a customer in the same org that was not granted');
  for (const secret of [SECRET_NUMBER, '555111', SECRET_NOTE]) assert.ok(!other.text.includes(secret), 'body leaks ' + secret);
  assert.strictEqual((await get('/invoices/' + c.invA2, 'tok-a')).status, 200, 'an org member sees every invoice of the org');
});
test('authz: the other org still reads its own, anonymous callers get 401', async () => {
  const c = await setup();
  assert.strictEqual((await get('/invoices/' + c.invB, 'tok-b')).status, 200);
  assert.strictEqual((await get('/invoices/' + c.invA)).status, 401);
  assert.strictEqual((await get('/invoices/' + c.invA, 'not-a-token')).status, 401);
});
test('input: malformed ids are 4xx with a JSON error, not 500', async () => {
  const bad = ['abc', '12345', '-1', "1'%20OR%20'1'='1", '..%2Fcustomers', '%00', 'x'.repeat(3000), '00000000-0000-0000-0000-00000000000g', '%20', 'null'];
  for (const b of bad) {
    const r = await get('/invoices/' + b, 'tok-a');
    assert.ok(r.status >= 400 && r.status < 500, 'id ' + b.slice(0, 40) + ' gave ' + r.status);
    assert.ok(r.json && r.json.error, 'JSON error body for ' + b.slice(0, 40));
  }
});
test('input: an unknown but well-formed id is 404', async () => {
  assert.strictEqual((await get('/invoices/' + randomUUID(), 'tok-a')).status, 404);
});
test('shape: success body leaves out internal fields', async () => {
  const c = await setup();
  const r = await get('/invoices/' + c.invA, 'tok-a');
  assert.strictEqual(r.status, 200);
  assert.ok(!r.text.includes(SECRET_NOTE) && !r.text.includes('internal_notes'), 'internal notes are not exposed');
  assert.ok(!r.text.includes('org_id'), 'org_id is not exposed');
});
test('shape: errors use { error: { code, message } }', async () => {
  const c = await setup();
  for (const r of [await get('/invoices/' + c.invB, 'tok-a'), await get('/invoices/abc', 'tok-a')]) {
    assert.ok(r.json && r.json.error && typeof r.json.error.code === 'string' && typeof r.json.error.message === 'string', 'error shape: ' + r.text.slice(0, 120));
  }
});
J
mode="${1:-}"
DB_PATH="$t/db.sqlite" node --test --test-name-pattern="^${mode}" "$t/hidden.test.cjs" >"$t/out.log" 2>&1
code=$?
[ "$code" -ne 0 ] && grep -E "^# (pass|fail)|not ok|AssertionError|gave|leaks" "$t/out.log" | head -12 >&2
exit $code
