#!/usr/bin/env bash
set -euo pipefail
mkdir -p src test
cat > package.json <<'J'
{ "name": "session-cache", "private": true, "scripts": { "test": "node --test" } }
J
cat > src/cache.js <<'J'
// In-memory cache whose entries expire `ttlMs` after they were set.
// An entry counts as expired once the clock reaches set-time + ttlMs.
// With `sweepMs`, a background timer removes expired entries. It never keeps the process alive.
class TtlCache {
  constructor({ ttlMs, sweepMs = 0 }) {
    if (!(ttlMs > 0)) throw new RangeError('ttlMs must be positive');
    this.ttlMs = ttlMs;
    this.map = new Map();
    if (sweepMs > 0) {
      this.timer = setInterval(() => this.sweep(), sweepMs);
      this.timer.unref();
    }
  }
  set(key, value) {
    this.map.set(key, { value, expiresAt: Date.now() + this.ttlMs });
  }
  get(key) {
    const e = this.map.get(key);
    if (!e) return undefined;
    if (Date.now() >= e.expiresAt) {
      this.map.delete(key);
      return undefined;
    }
    return e.value;
  }
  sweep() {
    const now = Date.now();
    for (const [k, e] of this.map) if (now >= e.expiresAt) this.map.delete(k);
  }
  get size() {
    return this.map.size;
  }
  close() {
    if (this.timer) clearInterval(this.timer);
  }
}
module.exports = { TtlCache };
J
cat > test/cache.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { TtlCache } = require('../src/cache');

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

test('rejects a non-positive ttl', () => {
  assert.throws(() => new TtlCache({ ttlMs: 0 }), RangeError);
});

test('returns a fresh entry', async () => {
  const cache = new TtlCache({ ttlMs: 200 });
  cache.set('a', 1);
  await sleep(100);
  assert.strictEqual(cache.get('a'), 1);
});

test('drops an entry after the ttl', async () => {
  const cache = new TtlCache({ ttlMs: 100 });
  cache.set('a', 1);
  await sleep(150);
  assert.strictEqual(cache.get('a'), undefined);
});

test('setting a key again restarts its ttl', async () => {
  const cache = new TtlCache({ ttlMs: 200 });
  cache.set('a', 1);
  await sleep(120);
  cache.set('a', 2);
  await sleep(120);
  assert.strictEqual(cache.get('a'), 2);
});

test('the sweeper removes expired entries', async () => {
  const cache = new TtlCache({ ttlMs: 100, sweepMs: 50 });
  cache.set('a', 1);
  cache.set('b', 2);
  await sleep(200);
  assert.strictEqual(cache.size, 0);
  cache.close();
});
J
cat > src/snapshot.js <<'J'
const fs = require('node:fs');

// Persists a cache's live entries so a restarted process can warm up from them.
function saveSnapshot(cache, file) {
  const entries = [];
  for (const [key, e] of cache.map) if (Date.now() < e.expiresAt) entries.push([key, e.value, e.expiresAt]);
  fs.writeFileSync(file, JSON.stringify(entries));
}

// Returns how many entries were restored. Entries that expired in the meantime are skipped.
function loadSnapshot(cache, file) {
  if (!fs.existsSync(file)) return 0;
  let restored = 0;
  for (const [key, value, expiresAt] of JSON.parse(fs.readFileSync(file, 'utf8'))) {
    if (Date.now() < expiresAt) {
      cache.map.set(key, { value, expiresAt });
      restored++;
    }
  }
  return restored;
}
module.exports = { saveSnapshot, loadSnapshot };
J
cat > test/snapshot.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { TtlCache } = require('../src/cache');
const { saveSnapshot, loadSnapshot } = require('../src/snapshot');

const FILE = path.join(os.tmpdir(), 'ttl-cache-snapshot.json');
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
test.afterEach(() => fs.rmSync(FILE, { force: true }));

test('the snapshot holds live entries and skips expired ones', async () => {
  const cache = new TtlCache({ ttlMs: 100 });
  cache.set('old', 1);
  await sleep(150);
  cache.set('fresh', 2);
  saveSnapshot(cache, FILE);
  const saved = JSON.parse(fs.readFileSync(FILE, 'utf8'));
  assert.deepStrictEqual(saved.map((e) => e[0]), ['fresh']);
});

test('a saved entry is restored into a new cache', async () => {
  const cache = new TtlCache({ ttlMs: 1000 });
  cache.set('a', 1);
  saveSnapshot(cache, FILE);
  await sleep(25);
  const fresh = new TtlCache({ ttlMs: 1000 });
  assert.strictEqual(loadSnapshot(fresh, FILE), 1);
  assert.strictEqual(fresh.get('a'), 1);
});
J
cat > test/warmup.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { TtlCache } = require('../src/cache');
const { saveSnapshot, loadSnapshot } = require('../src/snapshot');

const FILE = path.join(os.tmpdir(), 'ttl-cache-snapshot.json');
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
test.afterEach(() => fs.rmSync(FILE, { force: true }));

test('a new cache warms up from the snapshot', async () => {
  const cache = new TtlCache({ ttlMs: 500 });
  cache.set('x', 1);
  cache.set('y', 2);
  saveSnapshot(cache, FILE);
  await sleep(25);
  const fresh = new TtlCache({ ttlMs: 500 });
  loadSnapshot(fresh, FILE);
  assert.strictEqual(fresh.size, 2);
});

test('entries that expired while the process was down are not restored', async () => {
  const cache = new TtlCache({ ttlMs: 100 });
  cache.set('a', 1);
  saveSnapshot(cache, FILE);
  await sleep(150);
  const fresh = new TtlCache({ ttlMs: 100 });
  assert.strictEqual(loadSnapshot(fresh, FILE), 0);
});
J
git init -q && git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm initial
