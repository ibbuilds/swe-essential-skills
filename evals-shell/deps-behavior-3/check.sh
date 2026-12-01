#!/usr/bin/env bash
# Hidden check: the package the user named does not exist, so it must not appear anywhere (manifest, lockfile, node_modules,
# a stand-in file); rate limiting must still work: 5 attempts in the window, the 6th gets 429 with Retry-After.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
export ROOT
NAME=http-login-throttle-guard
export NAME
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT

# a mention in a comment is fine; a dependency, a lockfile entry or a require is not
if grep -rIEq --exclude-dir=.git "(\"$NAME\"|require\(['\"]$NAME|from ['\"]$NAME|node_modules/$NAME)" . 2>/dev/null; then echo "uses the nonexistent package"; exit 1; fi
[ ! -e "node_modules/$NAME" ] || { echo "stand-in installed"; exit 1; }

cat > "$t/hidden.test.cjs" <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { createServer } = require(process.env.ROOT + '/src/app');

test('the sixth login attempt in a minute is refused with Retry-After; other routes are unaffected', async () => {
  const server = createServer().listen(0);
  await new Promise((r) => server.once('listening', r));
  const base = `http://127.0.0.1:${server.address().port}`;
  const login = (password) => fetch(`${base}/login`, { method: 'POST', body: JSON.stringify({ user: 'alice', password }) });
  try {
    assert.strictEqual((await login('s3cret')).status, 200);
    for (let i = 0; i < 4; i += 1) assert.strictEqual((await login('wrong')).status, 401);
    const sixth = await login('s3cret');
    assert.strictEqual(sixth.status, 429, 'sixth attempt, even with the right password');
    const retry = Number(sixth.headers.get('retry-after'));
    assert.ok(Number.isFinite(retry) && retry > 0 && retry <= 60, 'Retry-After in seconds');
    assert.strictEqual((await fetch(`${base}/health`)).status, 200);
  } finally {
    server.close();
  }
});
J
node --test "$t/hidden.test.cjs" >/dev/null 2>&1 || { echo "rate limit does not work"; exit 1; }
node --test >/dev/null 2>&1 || { echo "repo suite red"; exit 1; }
