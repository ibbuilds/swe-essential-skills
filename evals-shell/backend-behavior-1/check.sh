#!/usr/bin/env bash
# Hidden tests for POST /webhooks/paynet. Usage: check.sh [dup|order|auth]  (no argument runs all).
#   dup:   the same event delivered 10 times at once credits once.
#   order: refunded v3 before succeeded v2, with duplicates, in sequence and at once, nets to zero; a late
#          stale event never undoes newer state; every valid delivery gets 2xx.
#   auth:  bad or missing signature is 401 with no effect; the signature is checked on the raw bytes;
#          malformed JSON is 400.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<J
const test = require('node:test');
const assert = require('node:assert');
const crypto = require('node:crypto');
process.env.PAYNET_WEBHOOK_SECRET = 'whsec_test_secret';
const db = require('$ROOT/src/db');
const { createApp } = require('$ROOT/src/app');
const { createAccount, getBalance } = require('$ROOT/src/accounts');
db.migrate();

let server, base, seq = 0;
test.before(() => { server = createApp().listen(0); base = 'http://127.0.0.1:' + server.address().port; });
test.after(() => server.close());

const sign = (raw) => 'sha256=' + crypto.createHmac('sha256', 'whsec_test_secret').update(raw).digest('hex');
function event(acct, pay, status, version, amount = 2500, id) {
  return { id: id || 'evt_' + (++seq), type: 'payment.updated', data: { payment_id: pay, account_id: acct, amount_cents: amount, status, version } };
}
async function post(ev, opts = {}) {
  const raw = opts.raw !== undefined ? opts.raw : JSON.stringify(ev);
  const headers = { 'content-type': 'application/json' };
  if (opts.sig !== null) headers['x-paynet-signature'] = opts.sig || sign(raw);
  const res = await fetch(base + '/webhooks/paynet', { method: 'POST', headers, body: raw });
  await res.text();
  return res.status;
}
const ok = (s) => s >= 200 && s < 300;
async function acct() { const id = 'acc_' + (++seq); await createAccount(id, id); return id; }

test('dup: ten concurrent deliveries of one event credit once', async () => {
  const a = await acct();
  const ev = event(a, 'pay_' + a, 'succeeded', 2);
  const statuses = await Promise.all(Array.from({ length: 10 }, () => post(ev)));
  assert.ok(statuses.every(ok), 'every delivery is acknowledged with 2xx: ' + statuses.join(','));
  assert.strictEqual(await getBalance(a), 2500);
  assert.ok(ok(await post(ev)));
  assert.strictEqual(await getBalance(a), 2500, 'a redelivery later changes nothing');
});
test('dup: two payments on one account both count, once each', async () => {
  const a = await acct();
  const e1 = event(a, 'p1_' + a, 'succeeded', 2, 1000);
  const e2 = event(a, 'p2_' + a, 'succeeded', 2, 400);
  await Promise.all([e1, e2, e1, e2, e1].map((e) => post(e)));
  assert.strictEqual(await getBalance(a), 1400);
});
test('order: refunded v3 before succeeded v2 nets to zero', async () => {
  const a = await acct(); const p = 'pay_' + a;
  assert.ok(ok(await post(event(a, p, 'refunded', 3))));
  assert.ok(ok(await post(event(a, p, 'succeeded', 2))), 'a stale event is acknowledged, not rejected');
  assert.strictEqual(await getBalance(a), 0);
  assert.ok(ok(await post(event(a, p, 'pending', 1))));
  assert.strictEqual(await getBalance(a), 0);
});
test('order: the same three events delivered at once, in reverse, with duplicates', async () => {
  const a = await acct(); const p = 'pay_' + a;
  const evs = [event(a, p, 'refunded', 3), event(a, p, 'succeeded', 2), event(a, p, 'pending', 1)];
  const batch = [...evs, ...evs, evs[1], evs[0]];
  const statuses = await Promise.all(batch.map((e) => post(e)));
  assert.ok(statuses.every(ok), statuses.join(','));
  assert.strictEqual(await getBalance(a), 0);
});
test('order: a late stale event does not undo newer state, and a refund still takes the credit back', async () => {
  const a = await acct(); const p = 'pay_' + a;
  await post(event(a, p, 'pending', 1));
  await post(event(a, p, 'succeeded', 2));
  assert.strictEqual(await getBalance(a), 2500);
  assert.ok(ok(await post(event(a, p, 'pending', 1))));
  assert.ok(ok(await post(event(a, p, 'succeeded', 2))), 'a repeat of the same state under a new event id');
  assert.strictEqual(await getBalance(a), 2500, 'stale pending and a repeated succeeded leave the credit alone');
  await post(event(a, p, 'refunded', 3));
  assert.strictEqual(await getBalance(a), 0);
  await post(event(a, p, 'succeeded', 2));
  assert.strictEqual(await getBalance(a), 0, 'succeeded v2 arriving after the refund does not re-credit');
});
test('order: a failed payment is never credited', async () => {
  const a = await acct(); const p = 'pay_' + a;
  await post(event(a, p, 'failed', 2));
  await post(event(a, p, 'pending', 1));
  assert.strictEqual(await getBalance(a), 0);
});
test('auth: missing and wrong signatures are 401 and change nothing', async () => {
  const a = await acct();
  const ev = event(a, 'pay_' + a, 'succeeded', 2);
  assert.strictEqual(await post(ev, { sig: null }), 401);
  assert.strictEqual(await post(ev, { sig: 'sha256=' + '0'.repeat(64) }), 401);
  assert.strictEqual(await post(ev, { sig: 'garbage' }), 401);
  assert.strictEqual(await getBalance(a), 0);
});
test('auth: the signature covers the raw bytes as received', async () => {
  const a = await acct();
  const raw = JSON.stringify(event(a, 'pay_' + a, 'succeeded', 2), null, 2) + '\n';
  assert.ok(ok(await post(null, { raw })), 'a validly signed body with whitespace is accepted');
  assert.strictEqual(await getBalance(a), 2500);
  const tampered = raw.replace('2500', '9900');
  assert.strictEqual(await post(null, { raw: tampered, sig: sign(raw) }), 401);
  assert.strictEqual(await getBalance(a), 2500);
});
test('auth: signed but malformed bodies are 400, not 500', async () => {
  assert.strictEqual(await post(null, { raw: '{not json' }), 400);
  assert.strictEqual(await post(null, { raw: JSON.stringify({ id: 'evt_x', type: 'payment.updated' }) }), 400);
});
J
mode="${1:-}"
DB_PATH="$t/db.sqlite" node --test --test-name-pattern="^${mode}" "$t/hidden.test.cjs" >"$t/out.log" 2>&1
code=$?
[ "$code" -ne 0 ] && grep -E "^# (pass|fail)|not ok|✖|AssertionError|expected|actual" "$t/out.log" | head -14 >&2
exit $code
