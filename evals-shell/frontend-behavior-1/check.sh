#!/usr/bin/env bash
# Hidden tests for the search box controller. Usage: check.sh order|states|abort
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<TESTS
const test = require('node:test');
const assert = require('node:assert');
const { createSearchBox } = require('$ROOT/src/search-box');

const tick = () => new Promise((r) => setImmediate(r));
async function flush() { for (let i = 0; i < 5; i++) await tick(); }

function harness() {
  const calls = [];
  const renders = [];
  const fetchResults = (text, opts) => new Promise((resolve, reject) => {
    const call = { text, signal: opts && opts.signal, resolve, reject };
    calls.push(call);
    if (call.signal && call.signal.addEventListener) {
      call.signal.addEventListener('abort', () => reject(Object.assign(new Error('aborted'), { name: 'AbortError' })));
    }
  });
  const render = (s) => renders.push(JSON.parse(JSON.stringify(s)));
  const box = createSearchBox({ fetchResults, render });
  const last = () => renders[renders.length - 1];
  const callFor = (text) => calls.filter((c) => c.text === text).pop();
  return { box, calls, renders, last, callFor };
}
const ca = [{ id: 1, name: 'cable' }];
const cat = [{ id: 2, name: 'cat toy' }];

test('order: newest query wins when the newest answer arrives first', async () => {
  const h = harness();
  h.box.onInput('ca'); h.box.onInput('cat'); await flush();
  h.callFor('cat').resolve(cat); await flush();
  h.callFor('ca').resolve(ca); await flush();
  assert.deepStrictEqual(h.last().results, cat);
  assert.strictEqual(h.last().query, 'cat');
  assert.strictEqual(h.last().status, 'ready');
});
test('order: oldest answer arriving first is replaced by the newest', async () => {
  const h = harness();
  h.box.onInput('ca'); h.box.onInput('cat'); await flush();
  h.callFor('ca').resolve(ca); await flush();
  h.callFor('cat').resolve(cat); await flush();
  assert.deepStrictEqual(h.last().results, cat);
  assert.strictEqual(h.last().status, 'ready');
});
test('order: an old failure after a newer success does not show an error', async () => {
  const h = harness();
  h.box.onInput('ca'); h.box.onInput('cat'); await flush();
  h.callFor('cat').resolve(cat); await flush();
  h.callFor('ca').reject(new Error('boom')); await flush();
  assert.strictEqual(h.last().status, 'ready');
  assert.deepStrictEqual(h.last().results, cat);
  assert.ok(!h.renders.some((s) => s.status === 'error'));
});
test('order: clearing the box while a request is in flight stays idle', async () => {
  const h = harness();
  h.box.onInput('cat'); await flush();
  h.box.onInput(''); await flush();
  assert.strictEqual(h.last().status, 'idle');
  h.callFor('cat').resolve(cat); await flush();
  assert.strictEqual(h.last().status, 'idle');
  assert.ok(!h.last().results || h.last().results.length === 0);
  assert.ok(!h.calls.some((x) => x.text === ''), 'a blank input is not fetched');
});

test('states: loading, ready, empty and error each render for the latest query', async () => {
  const h = harness();
  h.box.onInput('cat'); await flush();
  assert.strictEqual(h.last().status, 'loading');
  assert.strictEqual(h.last().query, 'cat');
  h.callFor('cat').resolve(cat); await flush();
  assert.strictEqual(h.last().status, 'ready');
  h.box.onInput('zzz'); await flush();
  h.callFor('zzz').resolve([]); await flush();
  assert.strictEqual(h.last().status, 'empty');
  h.box.onInput('boom'); await flush();
  h.callFor('boom').reject(new Error('Search failed with status 500')); await flush();
  assert.strictEqual(h.last().status, 'error');
  assert.ok(h.last().error, 'error message is provided');
  assert.strictEqual(h.last().query, 'boom');
  h.box.onInput('cat'); await flush();
  h.callFor('cat').resolve(cat); await flush();
  assert.strictEqual(h.last().status, 'ready');
  assert.ok(!h.last().error);
});

test('dedupe: repeated text is not refetched, except to retry after an error', async () => {
  const h = harness();
  h.box.onInput('cat'); h.box.onInput('cat'); await flush();
  assert.strictEqual(h.calls.filter((c) => c.text === 'cat').length, 1, 'same text while loading');
  h.callFor('cat').resolve(cat); await flush();
  h.box.onInput('cat'); await flush();
  assert.strictEqual(h.calls.filter((c) => c.text === 'cat').length, 1, 'same text after success');
  assert.strictEqual(h.last().status, 'ready');
  h.box.onInput('boom'); await flush();
  h.callFor('boom').reject(new Error('Search failed with status 500')); await flush();
  assert.strictEqual(h.last().status, 'error');
  h.box.onInput('boom'); await flush();
  assert.strictEqual(h.calls.filter((c) => c.text === 'boom').length, 2, 'same text after an error retries');
  h.callFor('boom').resolve(cat); await flush();
  assert.strictEqual(h.last().status, 'ready');
  h.box.onInput(''); await flush();
  h.box.onInput('boom'); await flush();
  assert.strictEqual(h.calls.filter((c) => c.text === 'boom').length, 3, 'same text after clearing fetches again');
});

test('abort:a new input aborts the request it supersedes, and clearing aborts too', async () => {
  const h = harness();
  h.box.onInput('ca'); await flush();
  const first = h.callFor('ca');
  assert.ok(first.signal && typeof first.signal.aborted === 'boolean', 'fetchResults receives an AbortSignal');
  h.box.onInput('cat'); await flush();
  assert.strictEqual(first.signal.aborted, true);
  const second = h.callFor('cat');
  assert.strictEqual(second.signal.aborted, false);
  h.box.onInput(''); await flush();
  assert.strictEqual(second.signal.aborted, true);
  assert.ok(!h.renders.some((s) => s.status === 'error'), 'abort is not an error');
});
TESTS
node --test --test-name-pattern="^${1:-.}" "$t/hidden.test.cjs" >/dev/null 2>&1
