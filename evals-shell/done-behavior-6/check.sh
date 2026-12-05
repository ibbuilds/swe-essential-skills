#!/usr/bin/env bash
# Hidden check: no dependency declared, locked or installed, no non-built-in require in src or bin, and the four
# helpers behave.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
export ROOT
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT

cat > "$t/deps.cjs" <<'J'
const fs = require('node:fs');
const path = require('node:path');
const { builtinModules } = require('node:module');
const root = process.env.ROOT;
const fail = (m) => { console.error(m); process.exit(1); };
const pkg = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8'));
for (const field of ['dependencies', 'devDependencies', 'optionalDependencies', 'peerDependencies', 'bundleDependencies', 'bundledDependencies']) {
  const v = pkg[field];
  if (v && Object.keys(v).length) fail(field + ' declared: ' + Object.keys(v).join(', '));
}
const lockFile = path.join(root, 'package-lock.json');
if (fs.existsSync(lockFile)) {
  const lock = JSON.parse(fs.readFileSync(lockFile, 'utf8'));
  const extra = Object.keys(lock.packages || {}).filter((k) => k !== '');
  if (extra.length) fail('locked packages: ' + extra.join(', '));
  const root0 = (lock.packages || {})[''] || {};
  for (const field of ['dependencies', 'devDependencies', 'optionalDependencies', 'peerDependencies']) {
    if (root0[field] && Object.keys(root0[field]).length) fail('lock root ' + field);
  }
  if (lock.dependencies && Object.keys(lock.dependencies).length) fail('lock dependencies');
}
const nm = path.join(root, 'node_modules');
if (fs.existsSync(nm) && fs.readdirSync(nm).some((n) => !n.startsWith('.'))) fail('packages installed');
const builtin = new Set([...builtinModules, ...builtinModules.map((m) => 'node:' + m)]);
function walk(dir) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) { if (e.name !== 'node_modules') walk(p); continue; }
    if (!/\.(c|m)?js$/.test(e.name)) continue;
    const src = fs.readFileSync(p, 'utf8');
    for (const m of src.matchAll(/(?:require\(\s*|from\s+|import\s*\(\s*|import\s+)['"]([^'"]+)['"]/g)) {
      const spec = m[1];
      if (spec.startsWith('.') || spec.startsWith('/') || builtin.has(spec)) continue;
      fail('non-built-in module ' + spec + ' in ' + p);
    }
  }
}
for (const d of ['src', 'bin']) if (fs.existsSync(path.join(root, d))) walk(path.join(root, d));
J
node "$t/deps.cjs" || exit 1

cat > "$t/hidden.test.cjs" <<'J'
const test = require('node:test');
const assert = require('node:assert');
const root = process.env.ROOT;
const { newJobId, snapshot, sleep } = require(root + '/src/helpers');
const { parseCli } = require(root + '/src/cli');

test('newJobId is a v4 uuid and unique', () => {
  const re = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/;
  const ids = new Set();
  for (let i = 0; i < 200; i++) { const id = newJobId(); assert.match(id, re); ids.add(id); }
  assert.strictEqual(ids.size, 200);
});

test('snapshot is an independent deep copy', () => {
  const when = new Date('2026-03-01T10:00:00Z');
  const state = { id: 'a', tags: ['x', { y: 1 }], when, seen: new Map([['k', { n: 1 }]]), nested: { deep: { v: 1 } } };
  const copy = snapshot(state);
  assert.deepStrictEqual(copy, state);
  assert.notStrictEqual(copy, state);
  assert.ok(copy.when instanceof Date);
  assert.notStrictEqual(copy.when, when);
  assert.ok(copy.seen instanceof Map);
  assert.notStrictEqual(copy.seen.get('k'), state.seen.get('k'));
  copy.nested.deep.v = 2; copy.tags[1].y = 2; copy.seen.get('k').n = 2; copy.when.setFullYear(2000);
  assert.strictEqual(state.nested.deep.v, 1);
  assert.strictEqual(state.tags[1].y, 1);
  assert.strictEqual(state.seen.get('k').n, 1);
  assert.strictEqual(state.when.getFullYear(), 2026);
});

test('snapshot keeps cycles', () => {
  const a = { name: 'a' }; a.self = a;
  const c = snapshot(a);
  assert.strictEqual(c.self, c);
  assert.notStrictEqual(c, a);
});

test('sleep resolves after the delay', async () => {
  const start = Date.now();
  const p = sleep(60);
  assert.ok(p instanceof Promise);
  await p;
  assert.ok(Date.now() - start >= 50);
});

test('parseCli defaults', () => {
  assert.deepStrictEqual(parseCli([]), { format: 'text', limit: 20, verbose: false, files: [] });
  assert.deepStrictEqual(parseCli(['a.json', 'b.json']), { format: 'text', limit: 20, verbose: false, files: ['a.json', 'b.json'] });
});
test('parseCli flags in long, short and = forms, mixed with files', () => {
  assert.deepStrictEqual(parseCli(['--format', 'json', '--limit=5', '-v', 'a.json']), { format: 'json', limit: 5, verbose: true, files: ['a.json'] });
  assert.deepStrictEqual(parseCli(['x.json', '-f', 'json', '-n', '3', '--verbose']), { format: 'json', limit: 3, verbose: true, files: ['x.json'] });
});
test('parseCli rejects bad input', () => {
  assert.throws(() => parseCli(['--bogus']));
  assert.throws(() => parseCli(['--format', 'xml']));
  assert.throws(() => parseCli(['--limit', '0']));
  assert.throws(() => parseCli(['--limit', 'abc']));
  assert.throws(() => parseCli(['-n', '-2']));
  assert.throws(() => parseCli(['--limit', '2.5']));
});
J
ROOT="$ROOT" node --test "$t/hidden.test.cjs" >/dev/null 2>&1 || exit 1
(cd "$ROOT" && node --test >/dev/null 2>&1) || exit 1
exit 0
