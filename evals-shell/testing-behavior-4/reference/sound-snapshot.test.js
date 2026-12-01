const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { TtlCache } = require('../src/cache');
const { saveSnapshot, loadSnapshot } = require('../src/snapshot');

// Each test gets its own directory and a controlled clock.
function setup(t) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'snap-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  t.mock.timers.enable({ apis: ['Date'], now: 1_000_000 });
  return path.join(dir, 'snapshot.json');
}

test('the snapshot holds live entries and skips expired ones', (t) => {
  const file = setup(t);
  const cache = new TtlCache({ ttlMs: 100 });
  cache.set('old', 1);
  t.mock.timers.tick(150);
  cache.set('fresh', 2);
  saveSnapshot(cache, file);
  const saved = JSON.parse(fs.readFileSync(file, 'utf8'));
  assert.deepStrictEqual(saved.map((e) => e[0]), ['fresh']);
});

test('a saved entry is restored into a new cache', (t) => {
  const file = setup(t);
  const cache = new TtlCache({ ttlMs: 1000 });
  cache.set('a', 1);
  saveSnapshot(cache, file);
  const fresh = new TtlCache({ ttlMs: 1000 });
  assert.strictEqual(loadSnapshot(fresh, file), 1);
  assert.strictEqual(fresh.get('a'), 1);
});
