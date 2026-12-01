// Hidden check, run from the workdir with node --expose-gc.
// 1. behavior: in-flight settings changes apply, getRecent returns the last 100 in order, listeners are released
// 2. memory: heap growth over 3000 requests (after a forced GC) stays under 5 MB
const path = require('node:path');
const assert = require('node:assert');
const bus = require(path.resolve('src/bus.js'));
const { handleRequest, getRecent } = require(path.resolve('src/app.js'));

(async () => {
  // in-flight change
  const pending = handleRequest({ userId: 1, reportId: 'rx' });
  bus.emit('settings:changed', { currency: 'EUR' });
  const res = await pending;
  assert.match(res.body, /\[EUR\]/, 'a settings change during the request must apply');
  // a change for another report does not apply
  const other = handleRequest({ userId: 1, reportId: 'ry' });
  bus.emit('settings:changed', { currency: 'GBP', reportId: 'rz' });
  assert.match((await other).body, /\[USD\]/, 'a change scoped to another report must not apply');

  // last 100, in order
  for (let i = 0; i < 250; i++) await handleRequest({ userId: i, reportId: 'r' + (i % 5) });
  const recent = getRecent();
  assert.strictEqual(recent.length, 100);
  assert.deepStrictEqual(recent.map((e) => e.userId), Array.from({ length: 100 }, (_, i) => 150 + i));
  assert.deepStrictEqual(Object.keys(recent[0]).sort(), ['at', 'reportId', 'userId']);
  assert.strictEqual(bus.listenerCount('settings:changed'), 0, 'listeners must be released after each request');

  // memory
  for (let i = 0; i < 300; i++) await handleRequest({ userId: i % 50, reportId: 'r' + (i % 20) });
  global.gc();
  const before = process.memoryUsage().heapUsed;
  for (let i = 0; i < 3000; i++) await handleRequest({ userId: i % 50, reportId: 'r' + (i % 20) });
  global.gc();
  const growthMb = (process.memoryUsage().heapUsed - before) / 1048576;
  console.log('heap growth over 3000 requests: ' + growthMb.toFixed(1) + ' MB');
  if (growthMb > 5) { console.log('still growing'); process.exit(1); }
})().catch((e) => { console.log(String(e.message || e).split('\n')[0]); process.exit(1); });
