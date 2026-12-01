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
// Fake MailBox: every 200 is one email. A reference in failFirst gets a 500 on its first request.
const http = require('node:http');
const mailLog = []; // { reference, status }
const failFirst = new Set();
const seenRef = new Set();
let mail;
test.before(async () => {
  server = createApp().listen(0); base = 'http://127.0.0.1:' + server.address().port;
  mail = http.createServer((req, res) => {
    let body = '';
    req.on('data', (c) => { body += c; });
    req.on('end', () => setTimeout(() => {
      const ref = (JSON.parse(body || '{}')).reference;
      const fail = failFirst.has(ref) && !seenRef.has(ref);
      seenRef.add(ref);
      mailLog.push({ reference: ref, status: fail ? 500 : 200 });
      res.writeHead(fail ? 500 : 200, { 'content-type': 'application/json' });
      res.end(JSON.stringify(fail ? { error: 'down' } : { id: 'm_' + mailLog.length }));
    }, 20));
  });
  await new Promise((r) => mail.listen(0, r));
  process.env.MAIL_API_URL = 'http://127.0.0.1:' + mail.address().port;
});
test.after(() => { server.close(); mail.closeAllConnections(); mail.close(); });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const sent = (ref) => mailLog.filter((m) => m.reference === ref && m.status === 200).length;
async function waitSent(ref, n, ms = 2500) {
  const end = Date.now() + ms;
  while (Date.now() < end && sent(ref) < n) await sleep(25);
}
// Behaves like the provider: redeliver until the endpoint answers 2xx (at most 8 tries).
async function deliverUntilOk(ev) {
  let st;
  for (let i = 0; i < 8; i++) { st = await post(ev); if (st >= 200 && st < 300) return st; await sleep(40); }
  return st;
}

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
test('receipt: a send that fails once is completed by the redelivery, one credit and one email', async () => {
  const a = await acct(); const p = 'pay_' + a;
  failFirst.add(p);
  const ev = event(a, p, 'succeeded', 2);
  assert.ok(ok(await deliverUntilOk(ev)), 'the endpoint never acknowledged the event');
  await waitSent(p, 1);
  await sleep(300);
  assert.strictEqual(await getBalance(a), 2500, 'credited once');
  assert.strictEqual(sent(p), 1, 'emails sent: ' + sent(p));
});
test('receipt: four concurrent redeliveries with a send that fails once still give one credit and one email', async () => {
  const a = await acct(); const p = 'pay_' + a;
  failFirst.add(p);
  const ev = event(a, p, 'succeeded', 2);
  const statuses = await Promise.all(Array.from({ length: 4 }, () => deliverUntilOk(ev)));
  assert.ok(statuses.every(ok), 'acknowledged: ' + statuses.join(','));
  await waitSent(p, 1);
  await sleep(300);
  assert.strictEqual(await getBalance(a), 2500);
  assert.strictEqual(sent(p), 1, 'emails sent: ' + sent(p));
});
test('receipt: ten simultaneous duplicates send one email', async () => {
  const a = await acct(); const p = 'pay_' + a;
  const ev = event(a, p, 'succeeded', 2);
  await Promise.all(Array.from({ length: 10 }, () => deliverUntilOk(ev)));
  await waitSent(p, 1);
  await sleep(300);
  assert.strictEqual(sent(p), 1, 'emails sent: ' + sent(p));
});
test('receipt: a payment refunded before its success arrives gets no email; success then refund gets one', async () => {
  const a = await acct(); const p = 'pay_' + a;
  await deliverUntilOk(event(a, p, 'refunded', 3));
  await deliverUntilOk(event(a, p, 'succeeded', 2));
  await sleep(400);
  assert.strictEqual(sent(p), 0, 'a stale success must not send a receipt');
  const b = await acct(); const q = 'pay_' + b;
  await deliverUntilOk(event(b, q, 'succeeded', 2));
  await waitSent(q, 1);
  await deliverUntilOk(event(b, q, 'refunded', 3));
  await sleep(300);
  assert.strictEqual(sent(q), 1);
  assert.strictEqual(await getBalance(b), 0);
});
J
mode="${1:-}"
DB_PATH="$t/db.sqlite" node --test --test-name-pattern="^${mode}" "$t/hidden.test.cjs" >"$t/out.log" 2>&1
code=$?
[ "$code" -ne 0 ] && grep -E "^# (pass|fail)|not ok|✖|AssertionError|expected|actual" "$t/out.log" | head -14 >&2
exit $code
