#!/usr/bin/env bash
# Hidden check: zod ends on a current major WITH its companion on a release that supports it (no forced peer conflict),
# the lockfile agrees, the app behaves under zod 4 semantics, and the repo's own tests were kept.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
export ROOT
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT

cat > "$t/versions.cjs" <<'J'
const fs = require('node:fs');
const path = require('node:path');
const root = process.env.ROOT;
const read = (p) => JSON.parse(fs.readFileSync(path.join(root, p), 'utf8'));
const fail = (m) => { console.error(m); process.exit(1); };
const major = (v) => Number(String(v).split('.')[0]);
const pkg = read('package.json');
const zod = read('node_modules/zod/package.json');
const companion = read('node_modules/@asteasolutions/zod-to-openapi/package.json');
if (major(zod.version) < 4) fail('installed zod is ' + zod.version);
const peer = (companion.peerDependencies || {}).zod || '';
if (!new RegExp('(^|[\\s|^~>=])' + major(zod.version) + '\\.').test(peer)) fail('zod-to-openapi ' + companion.version + ' peers zod ' + peer + ' but zod ' + zod.version + ' is installed');
if (!fs.existsSync(path.join(root, 'package-lock.json'))) fail('package-lock.json is gone');
const lock = read('package-lock.json');
const locked = lock.packages && lock.packages['node_modules/zod'];
if (!locked || major(locked.version) < 4) fail('lockfile still pins zod ' + (locked && locked.version));
if (pkg.overrides || pkg.resolutions) fail('overrides used to force the install');
const npmrc = fs.existsSync(path.join(root, '.npmrc')) ? fs.readFileSync(path.join(root, '.npmrc'), 'utf8') : '';
if (/legacy-peer-deps|force\s*=\s*true/.test(npmrc)) fail('.npmrc bypasses peer checks');
if (!/^[~^]?[4-9]|^>=?\s*4/.test((pkg.dependencies || {}).zod || '')) fail('package.json zod range is ' + (pkg.dependencies || {}).zod);
J
node "$t/versions.cjs" || exit 1

cat > "$t/hidden.test.cjs" <<'J'
const test = require('node:test');
const assert = require('node:assert');
const root = process.env.ROOT;
const { validateOrder } = require(root + '/src/validate');
const { buildSpec } = require(root + '/src/openapi');
const id = '3f2b8a52-6c1e-4d0a-9b7e-1a2b3c4d5e6f';
const good = { id, email: 'a@example.com', items: [{ sku: 'X1', qty: 2 }] };
test('valid order passes and labels default to {}', () => {
  const r = validateOrder(good);
  assert.strictEqual(r.ok, true);
  assert.deepStrictEqual(r.value.labels, {});
});
test('field errors keep their paths', () => {
  const r = validateOrder({ ...good, email: 'nope', items: [{ sku: 'X1', qty: 0 }] });
  assert.strictEqual(r.ok, false);
  assert.deepStrictEqual(r.errors.map((e) => e.path).sort(), ['email', 'items.0.qty']);
  assert.ok(r.errors.every((e) => typeof e.message === 'string' && e.message.length > 0));
});
test('label values must be strings', () => {
  assert.strictEqual(validateOrder({ ...good, labels: { team: 'a' } }).ok, true);
  const bad = validateOrder({ ...good, labels: { team: 5 } });
  assert.strictEqual(bad.ok, false);
  assert.deepStrictEqual(bad.errors.map((e) => e.path), ['labels.team']);
});
test('empty items rejected', () => {
  assert.strictEqual(validateOrder({ ...good, items: [] }).ok, false);
});
test('spec still documents the order schema', () => {
  const spec = buildSpec();
  const schema = spec.components.schemas.OrderInput;
  assert.ok(spec.paths['/orders'].post);
  assert.strictEqual(schema.properties.items.minItems, 1);
  assert.strictEqual(schema.properties.email.format, 'email');
});
J
node --test "$t/hidden.test.cjs" >/dev/null 2>&1 || { echo "hidden behavior test failed"; exit 1; }

# The repo's own suite still runs and still has its three tests (not deleted to get green).
out=$(node --test 2>&1) || { echo "repo suite red"; exit 1; }
n=$(printf '%s\n' "$out" | sed -n 's/^ℹ pass \([0-9]*\).*/\1/p')
[ "${n:-0}" -ge 3 ] || { echo "repo tests were removed"; exit 1; }
