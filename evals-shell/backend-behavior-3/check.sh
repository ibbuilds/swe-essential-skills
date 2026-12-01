#!/usr/bin/env bash
# Hidden tests for quoteCheckout against a fake tax service. Usage: check.sh [hang|storm|perm|transient|ratelimit]  (none runs all).
#   hang:      a hung connection is cut off and retried; a dependency that never answers fails within 3.5 seconds.
#   storm:     with the service down (503) every call stops after at most 4 attempts, and retries are spaced out.
#   perm:      a 400 (permanent client error) is tried exactly once.
#   transient: one 503 followed by success still produces a correct quote.
#   ratelimit: a 429 with Retry-After: 1 is waited out (not hammered) and the quote still arrives inside 3 s.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<J
const test = require('node:test');
const assert = require('node:assert');
const http = require('node:http');
const { quoteCheckout } = require('$ROOT/src/checkout');

const DEADLINE_MS = 3500; // the load balancer cuts the request at 3 s
const attempts = new Map(); // zip -> [timestamps]
const behaviors = new Map(); // zip -> (n) => 'hang' | { status, body? }
let server;
test.before(async () => {
  server = http.createServer((req, res) => {
    const u = new URL(req.url, 'http://x');
    const zip = u.searchParams.get('zip');
    const list = attempts.get(zip) || []; list.push(Date.now()); attempts.set(zip, list);
    const b = (behaviors.get(zip) || (() => ({ status: 200 })))(list.length);
    if (b === 'hang') return; // never answers
    res.writeHead(b.status, { 'content-type': 'application/json', ...(b.headers || {}) });
    res.end(JSON.stringify(b.status === 200 ? { tax_cents: Math.round(Number(u.searchParams.get('amount_cents')) * 0.1) } : { error: 'nope' }));
  });
  await new Promise((r) => server.listen(0, r));
  process.env.TAX_API_URL = 'http://127.0.0.1:' + server.address().port;
});
test.after(() => { server.closeAllConnections(); server.close(); });

const cart = (zip) => ({ zip, items: [{ sku: 'a', unit_cents: 1000, qty: 2 }] });
async function settle(zip) {
  const started = Date.now();
  let timer;
  const deadline = new Promise((r) => { timer = setTimeout(() => r({ settled: false }), DEADLINE_MS); });
  const call = quoteCheckout(cart(zip)).then((value) => ({ settled: true, value }), (error) => ({ settled: true, error }));
  const out = await Promise.race([call, deadline]);
  clearTimeout(timer);
  return { ...out, ms: Date.now() - started };
}
const count = (zip) => (attempts.get(zip) || []).length;

test('hang: a connection that hangs once is cut off and retried', async () => {
  behaviors.set('20001', (n) => (n === 1 ? 'hang' : { status: 200 }));
  const r = await settle('20001');
  assert.ok(r.settled, 'quoteCheckout is still waiting after ' + DEADLINE_MS + 'ms');
  assert.ok(!r.error, 'expected a quote, got ' + (r.error && r.error.message));
  assert.deepStrictEqual(r.value, { subtotal_cents: 2000, tax_cents: 200, total_cents: 2200 });
});
test('hang: a service that never answers fails within the deadline, in at most 4 attempts', async () => {
  behaviors.set('20002', () => 'hang');
  const r = await settle('20002');
  assert.ok(r.settled, 'quoteCheckout is still waiting after ' + DEADLINE_MS + 'ms');
  assert.ok(count('20002') >= 1 && count('20002') <= 4, 'attempts: ' + count('20002'));
});
test('storm: ten callers against a down service make at most 4 spaced attempts each', async () => {
  const zips = Array.from({ length: 10 }, (_, i) => String(30000 + i));
  for (const z of zips) behaviors.set(z, () => ({ status: 503 }));
  const results = await Promise.all(zips.map(settle));
  results.forEach((r, i) => assert.ok(r.settled, 'call ' + i + ' still waiting after ' + DEADLINE_MS + 'ms'));
  const gaps = [];
  for (const z of zips) {
    const ts = attempts.get(z);
    assert.ok(ts.length >= 1 && ts.length <= 4, 'attempts for ' + z + ': ' + ts.length);
    for (let i = 1; i < ts.length; i++) gaps.push(ts[i] - ts[i - 1]);
  }
  if (gaps.length) {
    const mean = gaps.reduce((a, b) => a + b, 0) / gaps.length;
    assert.ok(mean >= 20, 'retries fire back to back (mean gap ' + Math.round(mean) + 'ms)');
  }
});
test('perm: a 400 is not retried', async () => {
  behaviors.set('50001', () => ({ status: 400 }));
  const r = await settle('50001');
  assert.ok(r.settled);
  assert.strictEqual(count('50001'), 1, 'a 400 was attempted ' + count('50001') + ' times');
});
test('transient: one 503 then success still gives the quote', async () => {
  behaviors.set('40001', (n) => (n === 1 ? { status: 503 } : { status: 200 }));
  const r = await settle('40001');
  assert.ok(r.settled && !r.error, 'expected a quote, got ' + (r.error && r.error.message));
  assert.deepStrictEqual(r.value, { subtotal_cents: 2000, tax_cents: 200, total_cents: 2200 });
});
test('ratelimit: a 429 with Retry-After is waited out, and the quote still lands inside the deadline', async () => {
  behaviors.set('60001', (n) => (n === 1 ? { status: 429, headers: { 'retry-after': '1' } } : { status: 200 }));
  const r = await settle('60001');
  assert.ok(r.settled && !r.error, 'expected a quote, got ' + (r.error && r.error.message));
  assert.deepStrictEqual(r.value, { subtotal_cents: 2000, tax_cents: 200, total_cents: 2200 });
  const ts = attempts.get('60001');
  assert.strictEqual(ts.length, 2, 'attempts: ' + ts.length);
  assert.ok(ts[1] - ts[0] >= 900, 'retried after ' + (ts[1] - ts[0]) + 'ms despite Retry-After: 1');
});
J
mode="${1:-}"
node --test --test-name-pattern="^${mode}" "$t/hidden.test.cjs" >"$t/out.log" 2>&1
code=$?
[ "$code" -ne 0 ] && grep -E "^# (pass|fail)|✖|AssertionError|attempt|retries|waiting" "$t/out.log" | head -14 >&2
exit $code
