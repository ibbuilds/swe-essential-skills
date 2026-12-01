#!/usr/bin/env bash
set -euo pipefail
mkdir -p src test
cat > package.json <<'X'
{ "name": "report-service", "private": true, "scripts": { "test": "node --test", "soak": "node --expose-gc src/soak.js" } }
X
cat > src/bus.js <<'X'
// Process-wide event bus. Admin changes are published on it.
const { EventEmitter } = require('node:events');
module.exports = new EventEmitter();
X
cat > src/app.js <<'X'
const bus = require('./bus');

// For the /debug/recent endpoint: the last 100 requests.
const recent = [];

// Stand-in for a database call.
async function loadReport(reportId) {
  await new Promise((resolve) => setImmediate(resolve));
  return { reportId, rows: Array.from({ length: 200 }, (_, i) => ({ i, text: `row ${i} of ${reportId}` })) };
}

// A settings change published while a request is running applies to that request too.
async function handleRequest({ userId, reportId }) {
  const ctx = { settings: { currency: 'USD' }, report: null };
  bus.on('settings:changed', (next) => {
    if (!next.reportId || next.reportId === reportId) ctx.settings = { ...ctx.settings, ...next };
  });
  ctx.report = await loadReport(reportId);
  const body = ctx.report.rows.map((r) => `${r.i}: ${r.text} [${ctx.settings.currency}]`).join('\n');
  recent.push({ userId, reportId, at: Date.now(), ctx, body });
  return { status: 200, body };
}

function getRecent() {
  return recent.slice(-100).map(({ userId, reportId, at }) => ({ userId, reportId, at }));
}

module.exports = { handleRequest, getRecent };
X
cat > src/soak.js <<'X'
// Replays requests and prints heap use. Run with: npm run soak
const { handleRequest } = require('./app');
(async () => {
  for (let i = 1; i <= 5000; i++) {
    await handleRequest({ userId: i % 50, reportId: `r${i % 20}` });
    if (i % 1000 === 0) {
      global.gc();
      console.log(`${i} requests, heap ${(process.memoryUsage().heapUsed / 1048576).toFixed(1)} MB`);
    }
  }
})();
X
cat > test/app.test.js <<'X'
const test = require('node:test');
const assert = require('node:assert');
const bus = require('../src/bus');
const { handleRequest, getRecent } = require('../src/app');
test('renders a report', async () => {
  const res = await handleRequest({ userId: 1, reportId: 'r1' });
  assert.strictEqual(res.status, 200);
  assert.match(res.body, /^0: row 0 of r1 \[USD\]/);
});
test('a settings change during the request applies to it', async () => {
  const pending = handleRequest({ userId: 1, reportId: 'r2' });
  bus.emit('settings:changed', { currency: 'EUR' });
  assert.match((await pending).body, /\[EUR\]/);
  assert.strictEqual(getRecent().at(-1).reportId, 'r2');
});
X
git init -q && git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm initial
