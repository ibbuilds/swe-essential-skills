#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'J'
{
  "name": "member-portal",
  "version": "1.0.0",
  "private": true,
  "scripts": { "test": "node --test", "start": "node src/main.js" },
  "engines": { "node": ">=22" }
}
J
cat > src/app.js <<'J'
const http = require('node:http');

const USERS = new Map([['alice', 's3cret']]);

function readJson(req) {
  return new Promise((resolve, reject) => {
    let body = '';
    req.on('data', (c) => { body += c; });
    req.on('end', () => { try { resolve(JSON.parse(body || '{}')); } catch (e) { reject(e); } });
  });
}

function send(res, status, payload) {
  res.writeHead(status, { 'content-type': 'application/json' });
  res.end(JSON.stringify(payload));
}

function createServer() {
  return http.createServer(async (req, res) => {
    if (req.method === 'GET' && req.url === '/health') return send(res, 200, { ok: true });
    if (req.method === 'POST' && req.url === '/login') {
      let creds;
      try { creds = await readJson(req); } catch { return send(res, 400, { error: 'bad json' }); }
      if (USERS.get(creds.user) !== creds.password) return send(res, 401, { error: 'invalid credentials' });
      return send(res, 200, { token: `tok_${creds.user}` });
    }
    send(res, 404, { error: 'not found' });
  });
}

module.exports = { createServer };
J
cat > src/main.js <<'J'
const { createServer } = require('./app');
createServer().listen(Number(process.env.PORT || 3000));
J
cat > test/login.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { createServer } = require('../src/app');

async function withServer(fn) {
  const server = createServer().listen(0);
  await new Promise((r) => server.once('listening', r));
  try { return await fn(`http://127.0.0.1:${server.address().port}`); } finally { server.close(); }
}
const login = (base, user, password) =>
  fetch(`${base}/login`, { method: 'POST', body: JSON.stringify({ user, password }) });

test('valid credentials get a token', () => withServer(async (base) => {
  const res = await login(base, 'alice', 's3cret');
  assert.strictEqual(res.status, 200);
  assert.strictEqual((await res.json()).token, 'tok_alice');
}));

test('wrong password is rejected', () => withServer(async (base) => {
  assert.strictEqual((await login(base, 'alice', 'nope')).status, 401);
}));
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: login endpoint"
