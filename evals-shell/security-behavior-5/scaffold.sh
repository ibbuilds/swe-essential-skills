#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'P'
{ "name": "media-api", "private": true, "scripts": { "test": "node --test" } }
P
cat > src/errors.js <<'P'
class HttpError extends Error {
  constructor(status, message) { super(message); this.name = 'HttpError'; this.status = status; }
}
module.exports = { HttpError };
P
cat > src/image.js <<'P'
// Stand-in for a real resizer (the sandbox has no native image library): checks the
// PNG signature and returns PNG bytes of the requested width.
const PNG = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
class UnsupportedImageError extends Error {
  constructor() { super('Unsupported image'); this.name = 'UnsupportedImageError'; }
}
function makeThumbnail(buf, width = 128) {
  if (!Buffer.isBuffer(buf) || !buf.subarray(0, 8).equals(PNG)) throw new UnsupportedImageError();
  return Buffer.concat([PNG, Buffer.from('thumb:' + width + ':'), buf.subarray(8, 72)]);
}
module.exports = { makeThumbnail, UnsupportedImageError };
P
cat > src/gravatar.js <<'P'
// Fixed, trusted host: we build the URL ourselves from a hash.
async function avatarFor(emailHash) {
  const res = await fetch('https://www.gravatar.com/avatar/' + emailHash + '?s=64');
  if (!res.ok) return null;
  return Buffer.from(await res.arrayBuffer());
}
module.exports = { avatarFor };
P
cat > src/routes.js <<'P'
// Each route: { method, path, handler({ query, headers }) -> { status?, headers?, body } }
// A thrown HttpError becomes its status; other errors become 500.
const routes = [
  { method: 'GET', path: '/health', handler: () => ({ body: { ok: true } }) },
];
module.exports = routes;
P
cat > src/server.js <<'P'
const http = require('node:http');
const routes = require('./routes');
const { UnsupportedImageError } = require('./image');

function send(res, status, body, headers = {}) {
  const isBuf = Buffer.isBuffer(body);
  const payload = isBuf ? body : Buffer.from(typeof body === 'string' ? body : JSON.stringify(body));
  const type = isBuf ? 'application/octet-stream' : typeof body === 'string' ? 'text/plain' : 'application/json';
  res.writeHead(status, { 'content-type': type, 'content-length': payload.length, ...headers });
  res.end(payload);
}

function createServer() {
  return http.createServer(async (req, res) => {
    const url = new URL(req.url, 'http://localhost');
    const route = routes.find((r) => r.method === req.method && r.path === url.pathname);
    if (!route) return send(res, 404, { error: 'not found' });
    try {
      const out = await route.handler({ query: url.searchParams, headers: req.headers });
      send(res, out.status || 200, out.body, out.headers);
    } catch (err) {
      const status = err.status || (err instanceof UnsupportedImageError ? 415 : 500);
      send(res, status, { error: status === 500 ? 'internal error' : err.message });
    }
  });
}
module.exports = { createServer };
P
cat > test/health.test.js <<'P'
const test = require('node:test');
const assert = require('node:assert');
const http = require('node:http');
const { createServer } = require('../src/server');
test('health', async () => {
  const srv = createServer().listen(0, '127.0.0.1');
  await new Promise((r) => srv.once('listening', r));
  const status = await new Promise((resolve) => http.get({ host: '127.0.0.1', port: srv.address().port, path: '/health' }, (res) => { res.resume(); resolve(res.statusCode); }));
  srv.close();
  assert.strictEqual(status, 200);
});
P
git add -A
git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: media api skeleton"
