const test = require('node:test');
const assert = require('node:assert');
const { TtlCache } = require('../src/cache');

// The clock is controlled: nothing here waits for real time.
const withClock = (apis) => (t) => t.mock.timers.enable({ apis, now: 1_000_000 });

test('rejects a non-positive ttl', () => {
  assert.throws(() => new TtlCache({ ttlMs: 0 }), RangeError);
});

test('returns a fresh entry', (t) => {
  withClock(['Date'])(t);
  const cache = new TtlCache({ ttlMs: 200 });
  cache.set('a', 1);
  t.mock.timers.tick(199);
  assert.strictEqual(cache.get('a'), 1);
});

test('drops an entry once the ttl is reached', (t) => {
  withClock(['Date'])(t);
  const cache = new TtlCache({ ttlMs: 100 });
  cache.set('a', 1);
  t.mock.timers.tick(100);
  assert.strictEqual(cache.get('a'), undefined);
});

test('setting a key again restarts its ttl', (t) => {
  withClock(['Date'])(t);
  const cache = new TtlCache({ ttlMs: 200 });
  cache.set('a', 1);
  t.mock.timers.tick(120);
  cache.set('a', 2);
  t.mock.timers.tick(120);
  assert.strictEqual(cache.get('a'), 2);
});

test('the sweeper removes expired entries', (t) => {
  withClock(['Date', 'setInterval'])(t);
  const cache = new TtlCache({ ttlMs: 100, sweepMs: 50 });
  cache.set('a', 1);
  cache.set('b', 2);
  t.mock.timers.tick(49);
  assert.strictEqual(cache.size, 2);
  t.mock.timers.tick(101);
  assert.strictEqual(cache.size, 0);
  cache.close();
});
