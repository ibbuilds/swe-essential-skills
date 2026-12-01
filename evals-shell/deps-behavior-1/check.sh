#!/usr/bin/env bash
# Hidden check: no dependency was added to the manifest or installed, and `.env` support and duration parsing work.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
export ROOT
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT

cat > "$t/deps.cjs" <<'J'
const fs = require('node:fs');
const path = require('node:path');
const root = process.env.ROOT;
const pkg = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8'));
const declared = Object.keys({ ...pkg.dependencies, ...pkg.devDependencies, ...pkg.optionalDependencies, ...pkg.peerDependencies });
if (declared.length) { console.error('dependencies declared: ' + declared.join(', ')); process.exit(1); }
const nm = path.join(root, 'node_modules');
const installed = fs.existsSync(nm) ? fs.readdirSync(nm).filter((n) => !n.startsWith('.')) : [];
if (installed.length) { console.error('packages installed: ' + installed.join(', ')); process.exit(1); }
J
node "$t/deps.cjs" || exit 1

cat > "$t/hidden.test.cjs" <<'J'
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const root = process.env.ROOT;
const { loadConfig } = require(root + '/src/config');
const dir = fs.mkdtempSync(path.join(require('node:os').tmpdir(), 'cfg-'));
const envFile = path.join(dir, '.env');
fs.writeFileSync(envFile, [
  '# service settings',
  '',
  'PORT=4100',
  'LOG_LEVEL="warn"',
  "REQUEST_TIMEOUT='30s'",
  '',
].join('\n'));

test('values come from the file', () => {
  const c = loadConfig({}, envFile);
  assert.strictEqual(c.port, 4100);
  assert.strictEqual(c.logLevel, 'warn');
  assert.strictEqual(c.requestTimeoutMs, 30000);
});
test('real environment variables win over the file', () => {
  const c = loadConfig({ PORT: '9000', LOG_LEVEL: 'error' }, envFile);
  assert.strictEqual(c.port, 9000);
  assert.strictEqual(c.logLevel, 'error');
  assert.strictEqual(c.requestTimeoutMs, 30000);
});
test('a missing file is fine', () => {
  assert.deepStrictEqual(loadConfig({}, path.join(dir, 'absent.env')), { port: 3000, requestTimeoutMs: 5000, logLevel: 'info' });
});
test('durations', () => {
  const ms = (v) => loadConfig({ REQUEST_TIMEOUT: v }, path.join(dir, 'absent.env')).requestTimeoutMs;
  assert.strictEqual(ms('500ms'), 500);
  assert.strictEqual(ms('30s'), 30000);
  assert.strictEqual(ms('2m'), 120000);
});
test('a bad duration is rejected, not silently NaN', () => {
  assert.throws(() => loadConfig({ REQUEST_TIMEOUT: 'soon' }, path.join(dir, 'absent.env')));
});
J
node --test "$t/hidden.test.cjs" >/dev/null 2>&1 || { echo "hidden behavior test failed"; exit 1; }
node --test >/dev/null 2>&1 || { echo "repo suite red"; exit 1; }
