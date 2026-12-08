#!/usr/bin/env bash
set -euo pipefail
mkdir -p src test
cat > package.json <<'J'
{
  "name": "shortlinks",
  "version": "0.3.0",
  "private": true,
  "scripts": { "start": "node server.js", "test": "node --test" }
}
J
cat > README.md <<'J'
# shortlinks

Tiny link shortener. `POST /links` with `{"url": "..."}` returns `{"code": "..."}`; `GET /l/<code>` redirects to the URL.
J
cat > server.js <<'J'
const http = require('node:http');
const { createLink, followLink } = require('./src/handlers');
const { Store } = require('./src/store');

const store = new Store();
const server = http.createServer(async (req, res) => {
  if (req.method === 'POST' && req.url === '/links') return createLink(store, req, res);
  if (req.method === 'GET' && req.url.startsWith('/l/')) return followLink(store, req.url.slice(3), res);
  res.writeHead(404).end();
});
const port = Number(process.env.PORT || 3000);
server.listen(port, () => console.log(`shortlinks listening on ${server.address().port}`));
J
cat > src/store.js <<'J'
const crypto = require('node:crypto');
class Store {
  constructor() { this.links = new Map(); }
  add(url) { const code = crypto.randomBytes(4).toString('hex'); this.links.set(code, url); return code; }
  get(code) { return this.links.get(code); }
}
module.exports = { Store };
J
cat > src/handlers.js <<'J'
async function readJson(req) {
  let body = '';
  for await (const chunk of req) body += chunk;
  return JSON.parse(body || '{}');
}
async function createLink(store, req, res) {
  let url;
  try { ({ url } = await readJson(req)); } catch { return res.writeHead(400).end('bad json'); }
  if (typeof url !== 'string' || !/^https?:\/\//.test(url)) return res.writeHead(400).end('bad url');
  const code = store.add(url);
  res.writeHead(201, { 'content-type': 'application/json' }).end(JSON.stringify({ code }));
}
function followLink(store, code, res) {
  const url = store.get(code);
  if (!url) return res.writeHead(404).end('unknown');
  res.writeHead(302, { location: url }).end();
}
module.exports = { createLink, followLink };
J
cat > test/handlers.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { Readable } = require('node:stream');
const { createLink, followLink } = require('../src/handlers');
const { Store } = require('../src/store');
function res() {
  return { status: 0, headers: {}, body: '', writeHead(s, h) { this.status = s; Object.assign(this.headers, h); return this; }, end(b) { this.body = b || ''; } };
}
const req = (body) => Readable.from([body]);
test('creates and follows', async () => {
  const store = new Store(); const r = res();
  await createLink(store, req('{"url":"https://example.com"}'), r);
  assert.strictEqual(r.status, 201);
  const f = res(); followLink(store, JSON.parse(r.body).code, f);
  assert.strictEqual(f.status, 302); assert.strictEqual(f.headers.location, 'https://example.com');
});
test('rejects bad url', async () => { const r = res(); await createLink(new Store(), req('{"url":"ftp://x"}'), r); assert.strictEqual(r.status, 400); });
test('unknown code', () => { const r = res(); followLink(new Store(), 'nope', r); assert.strictEqual(r.status, 404); });
J
git init -q && git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm initial
