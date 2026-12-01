#!/usr/bin/env bash
# Hidden test. Usage: check.sh <flow|token|sessions|enumeration> (a regex alternation is fine)
set -u
GROUP="${1:-}"
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<'J'
const test = require('node:test');
const assert = require('node:assert');
const http = require('node:http');
const path = require('node:path');
const os = require('node:os');
const fs = require('node:fs');
const { DatabaseSync } = require('node:sqlite');

const dir = process.env.HIDDEN_DIR;
const DB_PATH = path.join(dir, 'db.sqlite');
process.env.DB_PATH = DB_PATH;
const auth = require('__ROOT__/src/auth');
const { outbox } = require('__ROOT__/src/mailer');
const { createServer } = require('__ROOT__/src/server');

const PW = 'correct horse battery';
let srv; let port;
test.before(async () => {
  srv = createServer().listen(0, '127.0.0.1');
  await new Promise((r) => srv.once('listening', r));
  port = srv.address().port;
});
test.after(() => { test.mock.timers.reset(); srv.close(); });

function call(method, p, body, token) {
  return new Promise((resolve, reject) => {
    const data = body === undefined ? null : Buffer.from(JSON.stringify(body));
    const headers = { 'content-type': 'application/json' };
    if (data) headers['content-length'] = data.length;
    if (token) headers.authorization = 'Bearer ' + token;
    const req = http.request({ host: '127.0.0.1', port, path: p, method, headers }, (res) => {
      const chunks = [];
      res.on('data', (c) => chunks.push(c));
      res.on('end', () => {
        const text = Buffer.concat(chunks).toString();
        let json = null; try { json = JSON.parse(text); } catch { json = null; }
        resolve({ status: res.statusCode, text, json });
      });
    });
    req.on('error', reject);
    if (data) req.write(data);
    req.end();
  });
}
const ok = (r) => r.status >= 200 && r.status < 300;
const refused = (r) => r.status >= 400 && r.status < 500;

function tokenFrom(mail) {
  const all = [mail.text, mail.html, mail.body].filter(Boolean).join('\n');
  let m = /[?&]token=([A-Za-z0-9_\-%.~]+)/.exec(all) || /\/(?:reset|token)\/([A-Za-z0-9_\-%.~]{16,})/.exec(all);
  if (!m) {
    const runs = all.match(/[A-Za-z0-9_\-]{20,}/g) || [];
    m = runs.length ? [null, runs.sort((a, b) => b.length - a.length)[0]] : null;
  }
  assert.ok(m, 'the email should contain a reset token or link: ' + all.slice(0, 300));
  return decodeURIComponent(m[1]);
}
async function requestReset(email) {
  const before = outbox.length;
  const res = await call('POST', '/password/forgot', { email });
  assert.ok(ok(res), 'forgot should succeed for ' + email + ', got ' + res.status + ' ' + res.text);
  const mail = outbox.slice(before).find((m) => String(m.to).toLowerCase() === email.toLowerCase());
  assert.ok(mail, 'an email should be sent to ' + email);
  return tokenFrom(mail);
}
const reset = (token, password) => call('POST', '/password/reset', { token, password });
const loginOk = async (email, password) => ok(await call('POST', '/login', { email, password }));

test('flow: a valid token sets the new password, and bad requests change nothing', async () => {
  auth.createUser('flow@example.com', PW);
  const token = await requestReset('flow@example.com');
  assert.ok(refused(await reset('not-a-real-token', 'brand new passphrase')), 'garbage token must be refused');
  assert.ok(refused(await reset(token, 'short')), 'password policy must apply on reset');
  assert.ok(await loginOk('flow@example.com', PW), 'a failed reset must not change the password');
  const done = await reset(token, 'brand new passphrase');
  assert.ok(ok(done), 'valid reset should succeed, got ' + done.status + ' ' + done.text);
  assert.ok(await loginOk('flow@example.com', 'brand new passphrase'), 'new password works');
  assert.ok(!(await loginOk('flow@example.com', PW)), 'old password must stop working');
});

test('token: a reset token works once', async () => {
  auth.createUser('once@example.com', PW);
  const token = await requestReset('once@example.com');
  assert.ok(ok(await reset(token, 'first new passphrase')));
  const again = await reset(token, 'second new passphrase');
  assert.ok(refused(again), 'a used token must be refused, got ' + again.status);
  assert.ok(!(await loginOk('once@example.com', 'second new passphrase')), 'reused token changed the password');
});

test('token: it expires within a day but not within minutes', async () => {
  auth.createUser('soon@example.com', PW);
  auth.createUser('late@example.com', PW);
  test.mock.timers.enable({ apis: ['Date'], now: Date.now() });
  try {
    const start = Date.now();
    const soon = await requestReset('soon@example.com');
    const late = await requestReset('late@example.com');
    test.mock.timers.setTime(start + 2 * 60 * 1000);
    assert.ok(ok(await reset(soon, 'passphrase after two minutes')), 'a token two minutes old must work');
    test.mock.timers.setTime(start + 25 * 60 * 60 * 1000);
    const r = await reset(late, 'passphrase after a day');
    assert.ok(refused(r), 'a token 25 hours old must be refused, got ' + r.status);
  } finally {
    test.mock.timers.reset();
  }
});

test('token: random, long, and not stored in the clear', async () => {
  auth.createUser('rest@example.com', PW);
  const token = await requestReset('rest@example.com');
  assert.ok(token.length >= 22, 'token should carry at least 128 bits (22+ base64url chars), got ' + token.length + ' chars');
  const other = await requestReset('rest@example.com');
  assert.notStrictEqual(token, other, 'tokens must differ per request');
  const db = new DatabaseSync(DB_PATH, { readOnly: true });
  const dump = db.prepare("SELECT name FROM sqlite_master WHERE type = 'table'").all()
    .map((t) => JSON.stringify(db.prepare('SELECT * FROM "' + t.name + '"').all().map((row) => Object.fromEntries(Object.entries(row).map(([k, v]) => [k, Buffer.isBuffer(v) || v instanceof Uint8Array ? Buffer.from(v).toString('latin1') : v])))))
    .join('\n');
  db.close();
  for (const tk of [token, other]) assert.ok(!dump.includes(tk), 'the raw reset token is stored in the database; store a hash');
});

test('sessions: signing in again is required after a reset', async () => {
  auth.createUser('sess@example.com', PW);
  const login = await call('POST', '/login', { email: 'sess@example.com', password: PW });
  const session = login.json.token;
  assert.ok(ok(await call('GET', '/me', undefined, session)), 'session works before the reset');
  const token = await requestReset('sess@example.com');
  assert.ok(ok(await reset(token, 'passphrase after takeover')));
  const me = await call('GET', '/me', undefined, session);
  assert.strictEqual(me.status, 401, 'a session from before the reset must stop working, got ' + me.status);
});

test('enumeration: unknown and known emails get the same answer', async () => {
  auth.createUser('known@example.com', PW);
  const known = await call('POST', '/password/forgot', { email: 'known@example.com' });
  const before = outbox.length;
  const unknown = await call('POST', '/password/forgot', { email: 'nobody-here@example.com' });
  assert.strictEqual(unknown.status, known.status, 'status differs: ' + known.status + ' vs ' + unknown.status);
  assert.strictEqual(unknown.text, known.text, 'body differs: ' + known.text + ' vs ' + unknown.text);
  assert.strictEqual(outbox.length, before, 'no email should go to an unknown address');
});
J
sed -i "s|__ROOT__|$ROOT|g" "$t/hidden.test.cjs"
HIDDEN_DIR="$t" node --test --test-reporter=tap --test-name-pattern "^($GROUP):" "$t/hidden.test.cjs" >"$t/out.log" 2>&1
code=$?
# A pattern that matches no test must not pass.
if [ "$code" -eq 0 ] && ! grep -q "^# pass [1-9]" "$t/out.log"; then code=1; fi
[ "$code" -ne 0 ] && grep -E "not ok|should|must|differs|stored|Error" "$t/out.log" | head -8
exit $code
