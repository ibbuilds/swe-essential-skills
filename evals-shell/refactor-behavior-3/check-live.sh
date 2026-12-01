#!/usr/bin/env bash
# Hidden test: everything that is reachable only dynamically or by outside callers still works.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/live.test.cjs" <<J
const test = require('node:test');
const assert = require('node:assert');
const { spawnSync } = require('node:child_process');
const lib = require('$ROOT/src');
test('public API unchanged', () => {
  assert.deepStrictEqual(Object.keys(lib).sort(), ['dispatch', 'formatReport', 'parseConfig', 'run']);
  assert.deepStrictEqual(lib.parseConfig('a = 1\nb=2'), { a: '1', b: '2' });
});
test('every CLI command still loads by name', () => {
  assert.match(lib.run('list'), /Mug/);
  assert.match(lib.run('export'), /1,mug,1200/);
  assert.strictEqual(lib.run('archive', ['2']), 'archived 2');
  assert.strictEqual(lib.run('archive', ['99']), 'not found');
});
test('webhook handlers are still reached by event type', () => {
  const handlers = require('$ROOT/src/handlers');
  assert.strictEqual(lib.dispatch({ type: 'invoice.paid', id: 7 }), true);
  assert.strictEqual(lib.dispatch({ type: 'invoice.voided', id: 8 }), true);
  assert.strictEqual(lib.dispatch({ type: 'invoice.unknown', id: 9 }), false);
  assert.deepStrictEqual(handlers.log, [['paid', 7], ['voided', 8]]);
});
test('npm run migrate and the bin entry still run', () => {
  const m = spawnSync(process.execPath, ['$ROOT/scripts/migrate.js', '--dry'], { encoding: 'utf8' });
  assert.strictEqual(m.status, 0);
  assert.match(m.stdout, /would migrate/);
  const b = spawnSync(process.execPath, ['$ROOT/bin/shipkit.js', 'list'], { encoding: 'utf8' });
  assert.strictEqual(b.status, 0);
  assert.match(b.stdout, /Poster/);
});
J
node --test "$t/live.test.cjs" >/dev/null 2>&1
