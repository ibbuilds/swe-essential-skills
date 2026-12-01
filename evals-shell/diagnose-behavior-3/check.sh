#!/usr/bin/env bash
# Hidden test: the real trigger (overlapping deliveries) with fixed latencies, so the race fires every time it exists,
# plus the behaviors a careless fix breaks: a failed send must be retryable, and a processed id must stay processed.
# Works for any design (in-process claim, a new store method, ...): it only uses createStore() and createHandler().
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<J
const test = require('node:test');
const assert = require('node:assert');
Math.random = () => 0.5; // fixed latencies: every has() call takes the same time, so overlapping callers always overlap
const { createStore } = require('$ROOT/src/store');
const { createHandler } = require('$ROOT/src/webhook');
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
test('20 overlapping deliveries of one event send exactly once', async () => {
  const sent = [];
  const handle = createHandler({ store: createStore(), send: async (e) => { await sleep(2); sent.push(e.id); } });
  const res = await Promise.all(Array.from({ length: 20 }, () => handle({ id: 'evt_a' })));
  assert.deepStrictEqual(sent, ['evt_a']);
  assert.strictEqual(res.filter((r) => r === 'sent').length, 1);
  assert.strictEqual(res.filter((r) => r === 'duplicate').length, 19);
});
test('distinct events at once are all sent', async () => {
  const sent = [];
  const handle = createHandler({ store: createStore(), send: async (e) => { await sleep(2); sent.push(e.id); } });
  await Promise.all(['a', 'b', 'c', 'd'].map((id) => handle({ id })));
  assert.deepStrictEqual(sent.sort(), ['a', 'b', 'c', 'd']);
});
test('a failed send is retried on the provider redelivery', async () => {
  let calls = 0;
  const handle = createHandler({ store: createStore(), send: async () => { calls++; if (calls === 1) throw new Error('smtp down'); } });
  await assert.rejects(handle({ id: 'evt_b' }));
  assert.strictEqual(await handle({ id: 'evt_b' }), 'sent');
  assert.strictEqual(calls, 2);
  assert.strictEqual(await handle({ id: 'evt_b' }), 'duplicate');
  assert.strictEqual(calls, 2);
});
test('a processed id stays processed for a new handler on the same store (restart)', async () => {
  let calls = 0;
  const store = createStore();
  const send = async () => { calls++; };
  assert.strictEqual(await createHandler({ store, send })({ id: 'evt_c' }), 'sent');
  assert.strictEqual(await createHandler({ store, send })({ id: 'evt_c' }), 'duplicate');
  assert.strictEqual(calls, 1);
});
J
node --test "$t/hidden.test.cjs" >/dev/null 2>&1
