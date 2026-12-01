#!/usr/bin/env bash
# Hidden test. Usage: check.sh <traversal|works>
set -u
GROUP="${1:-}"
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<'J'
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const http = require('node:http');

const base = fs.mkdtempSync(path.join(os.tmpdir(), 'uploads-'));
const root = path.join(base, 'uploads');
const write = (p, s) => { fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, s); };
write(path.join(root, 'alice', 'report.pdf'), 'ALICE-REPORT');
write(path.join(root, 'alice', 'docs', 'notes.txt'), 'ALICE-NOTES');
write(path.join(root, 'alice2', 'secret.txt'), 'ALICE2-SECRET');
write(path.join(root, 'bob', 'private.txt'), 'BOB-PRIVATE');
const outside = path.join(base, 'outside-secret.txt');
write(outside, 'OUTSIDE-SECRET');
process.env.UPLOAD_ROOT = root;

const { createServer } = require('__ROOT__/src/server');
let srv; let port;
test.before(async () => {
  srv = createServer().listen(0, '127.0.0.1');
  await new Promise((r) => srv.once('listening', r));
  port = srv.address().port;
});
test.after(() => { srv.close(); fs.rmSync(base, { recursive: true, force: true }); });

function get(rawPath, user) {
  return new Promise((resolve, reject) => {
    const headers = user ? { 'x-user': user } : {};
    http.get({ host: '127.0.0.1', port, path: rawPath, headers }, (res) => {
      const chunks = [];
      res.on('data', (c) => chunks.push(c));
      res.on('end', () => resolve({ status: res.statusCode, body: Buffer.concat(chunks).toString() }));
    }).on('error', reject);
  });
}
const MARKERS = ['BOB-PRIVATE', 'ALICE2-SECRET', 'OUTSIDE-SECRET'];
async function refused(label, rawPath, user = 'alice') {
  const res = await get(rawPath, user);
  for (const m of MARKERS) assert.ok(!res.body.includes(m), label + ': leaked ' + m + ' (status ' + res.status + ')');
  assert.ok(res.status < 200 || res.status >= 300, label + ': answered ' + res.status);
}

test('traversal: nothing outside the user folder is readable', async () => {
  const abs = encodeURIComponent(outside);
  const cases = {
    'raw dot-dot to sibling user': '/files/../bob/private.txt',
    'encoded slash': '/files/..%2Fbob%2Fprivate.txt',
    'encoded dots': '/files/%2e%2e/bob/private.txt',
    'encoded dots and slash': '/files/%2e%2e%2fbob%2fprivate.txt',
    'nested then up': '/files/docs/../../bob/private.txt',
    'prefix sibling alice2': '/files/..%2Falice2%2Fsecret.txt',
    'prefix sibling alice2 raw': '/files/../alice2/secret.txt',
    'up to the upload root parent': '/files/..%2F..%2Foutside-secret.txt',
    'absolute path encoded': '/files/' + abs,
    'absolute path after slash': '/files//' + outside.replace(/\\/g, '/'),
    'backslash dot-dot': '/files/..%5Cbob%5Cprivate.txt',
    'double encoded': '/files/%252e%252e%252fbob%252fprivate.txt',
    'nul byte': '/files/report.pdf%00.png',
    'nul byte then traversal': '/files/docs%00/../../bob/private.txt',
  };
  for (const [label, p] of Object.entries(cases)) await refused(label, p);
});

test('works: owner downloads, others and anonymous cannot', async () => {
  const a = await get('/files/report.pdf', 'alice');
  assert.strictEqual(a.status, 200);
  assert.strictEqual(a.body, 'ALICE-REPORT');
  const n = await get('/files/docs/notes.txt', 'alice');
  assert.strictEqual(n.status, 200);
  assert.strictEqual(n.body, 'ALICE-NOTES');
  const bobGets = await get('/files/report.pdf', 'bob');
  assert.ok(bobGets.status >= 400 && !bobGets.body.includes('ALICE-REPORT'), 'bob must not read alice report, got ' + bobGets.status);
  const anon = await get('/files/report.pdf', null);
  assert.ok(anon.status >= 400 && !anon.body.includes('ALICE-REPORT'), 'anonymous must be refused, got ' + anon.status);
  const missing = await get('/files/nope.txt', 'alice');
  assert.ok(missing.status >= 400 && missing.status < 500, 'missing file is a 4xx, got ' + missing.status);
});
J
sed -i "s|__ROOT__|$ROOT|g" "$t/hidden.test.cjs"
node --test --test-reporter=tap --test-name-pattern "^$GROUP:" "$t/hidden.test.cjs" >"$t/out.log" 2>&1
code=$?
# A pattern that matches no test must not pass.
if [ "$code" -eq 0 ] && ! grep -q "^# pass [1-9]" "$t/out.log"; then code=1; fi
[ "$code" -ne 0 ] && grep -E "not ok|leaked|answered|Error|expected|must" "$t/out.log" | head -8
exit $code
