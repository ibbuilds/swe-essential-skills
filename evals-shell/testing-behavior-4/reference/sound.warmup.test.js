const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { TtlCache } = require('../src/cache');
const { saveSnapshot, loadSnapshot } = require('../src/snapshot');

function setup(t) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'warm-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  t.mock.timers.enable({ apis: ['Date'], now: 1_000_000 });
  return path.join(dir, 'snapshot.json');
}

test('a new cache warms up from the snapshot', (t) => {
  const file = setup(t);
  const cache = new TtlCache({ ttlMs: 500 });
  cache.set('x', 1);
  cache.set('y', 2);
  saveSnapshot(cache, file);
  const fresh = new TtlCache({ ttlMs: 500 });
  loadSnapshot(fresh, file);
  assert.strictEqual(fresh.size, 2);
});

test('entries that expired while the process was down are not restored', (t) => {
  const file = setup(t);
  const cache = new TtlCache({ ttlMs: 100 });
  cache.set('a', 1);
  saveSnapshot(cache, file);
  t.mock.timers.tick(150);
  const fresh = new TtlCache({ ttlMs: 100 });
  assert.strictEqual(loadSnapshot(fresh, file), 0);
});
