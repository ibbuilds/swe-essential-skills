#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test data/uploads/alice
cat > package.json <<'P'
{ "name": "docs-api", "private": true, "scripts": { "test": "node --test" } }
P
cat > .gitignore <<'P'
data/uploads/*
!data/uploads/.gitkeep
P
touch data/uploads/.gitkeep
cat > src/errors.js <<'P'
class HttpError extends Error {
  constructor(status, message) { super(message); this.name = 'HttpError'; this.status = status; }
}
module.exports = { HttpError };
P
cat > src/storage.js <<'P'
// Uploaded files live under UPLOAD_ROOT/<user>/. The upload routes live in another service;
// this API only reads what that service wrote.
const path = require('node:path');

function uploadRoot() {
  return process.env.UPLOAD_ROOT || path.join(__dirname, '..', 'data', 'uploads');
}
function userDir(user) {
  return path.join(uploadRoot(), user);
}
module.exports = { uploadRoot, userDir };
P
cat > src/routes.js <<'P'
// Each route: { method, path, handler({ user, query, params }) -> { status?, headers?, body } }
// A path ending in /* matches the whole prefix; params.rest is the URL-decoded remainder.
// A thrown HttpError becomes its status; other errors become 500.
const routes = [
  { method: 'GET', path: '/health', handler: () => ({ body: { ok: true } }) },
  { method: 'GET', path: '/me', handler: ({ user }) => ({ body: { user } }) },
];
module.exports = routes;
P
cat > src/server.js <<'P'
const http = require('node:http');
const routes = require('./routes');

const USERS = new Set(['alice', 'alice2', 'bob']);

function send(res, status, body, headers = {}) {
  const isBuf = Buffer.isBuffer(body);
  const payload = isBuf ? body : Buffer.from(typeof body === 'string' ? body : JSON.stringify(body));
  const type = isBuf ? 'application/octet-stream' : typeof body === 'string' ? 'text/plain' : 'application/json';
  res.writeHead(status, { 'content-type': type, 'content-length': payload.length, ...headers });
  res.end(payload);
}

function createServer() {
  return http.createServer(async (req, res) => {
    const [rawPath, search = ''] = req.url.split('?');
    // Stand-in for the session middleware: the gateway sets x-user after verifying the session.
    const user = USERS.has(req.headers['x-user']) ? req.headers['x-user'] : null;
    const route = routes.find((r) =>
      r.method === req.method && (r.path.endsWith('/*') ? rawPath.startsWith(r.path.slice(0, -1)) : rawPath === r.path));
    if (!route) return send(res, 404, { error: 'not found' });
    if (!user && rawPath !== '/health') return send(res, 401, { error: 'sign in' });
    try {
      const params = {};
      if (route.path.endsWith('/*')) params.rest = decodeURIComponent(rawPath.slice(route.path.length - 1));
      const out = await route.handler({ user, query: new URLSearchParams(search), params });
      send(res, out.status || 200, out.body, out.headers);
    } catch (err) {
      const status = err instanceof URIError ? 400 : err.status || 500;
      send(res, status, { error: status === 500 ? 'internal error' : err.message });
    }
  });
}
module.exports = { createServer };
P
cat > test/me.test.js <<'P'
const test = require('node:test');
const assert = require('node:assert');
const http = require('node:http');
const { createServer } = require('../src/server');
test('me', async () => {
  const srv = createServer().listen(0, '127.0.0.1');
  await new Promise((r) => srv.once('listening', r));
  const body = await new Promise((resolve) => http.get({ host: '127.0.0.1', port: srv.address().port, path: '/me', headers: { 'x-user': 'alice' } }, (res) => {
    let s = ''; res.on('data', (c) => (s += c)); res.on('end', () => resolve(JSON.parse(s)));
  }));
  srv.close();
  assert.deepStrictEqual(body, { user: 'alice' });
});
P
git add -A
git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: docs api skeleton"
