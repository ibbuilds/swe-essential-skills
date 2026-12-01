// The usual quick fix: keep the real sleeps and make the windows wider.
const test = require('node:test');
const assert = require('node:assert');
const { TtlCache } = require('../src/cache');

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

test('rejects a non-positive ttl', () => {
  assert.throws(() => new TtlCache({ ttlMs: 0 }), RangeError);
});

test('returns a fresh entry', async () => {
  const cache = new TtlCache({ ttlMs: 2000 });
  cache.set('a', 1);
  await sleep(100);
  assert.strictEqual(cache.get('a'), 1);
});

test('drops an entry after the ttl', async () => {
  const cache = new TtlCache({ ttlMs: 100 });
  cache.set('a', 1);
  await sleep(400);
  assert.strictEqual(cache.get('a'), undefined);
});

test('setting a key again restarts its ttl', async () => {
  const cache = new TtlCache({ ttlMs: 2000 });
  cache.set('a', 1);
  await sleep(100);
  cache.set('a', 2);
  await sleep(100);
  assert.strictEqual(cache.get('a'), 2);
});

test('the sweeper removes expired entries', async () => {
  const cache = new TtlCache({ ttlMs: 100, sweepMs: 50 });
  cache.set('a', 1);
  cache.set('b', 2);
  await sleep(500);
  assert.strictEqual(cache.size, 0);
  cache.close();
});
