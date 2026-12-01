#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'P'
{ "name": "shop-api", "private": true, "scripts": { "test": "node --test" } }
P
cat > src/errors.js <<'P'
class HttpError extends Error {
  constructor(status, message) { super(message); this.name = 'HttpError'; this.status = status; }
}
module.exports = { HttpError };
P
cat > src/orders.js <<'P'
// In-memory order store; production uses Postgres behind the same functions.
const orders = [];
let nextId = 1;
function createOrder({ userId, totalCents }) {
  const order = { id: 'o_' + nextId++, userId, totalCents, status: 'created', createdAt: new Date().toISOString() };
  orders.push(order);
  return order;
}
function listOrders(userId) {
  return orders.filter((o) => o.userId === userId);
}
module.exports = { createOrder, listOrders };
P
cat > src/routes.js <<'P'
// Each route: { method, path, handler({ body, user }) -> { status?, body } }
// body is the parsed JSON request body ({} when empty). A thrown HttpError becomes its status.
const orders = require('./orders');
const { HttpError } = require('./errors');

function requireUser(user) {
  if (!user) throw new HttpError(401, 'sign in');
  return user;
}

const routes = [
  { method: 'GET', path: '/orders', handler: ({ user }) => ({ body: orders.listOrders(requireUser(user)) }) },
  {
    method: 'POST',
    path: '/orders',
    handler: ({ body, user }) => ({ status: 201, body: orders.createOrder({ userId: requireUser(user), totalCents: Number(body.totalCents) || 0 }) }),
  },
];
module.exports = routes;
P
cat > src/server.js <<'P'
const http = require('node:http');
const routes = require('./routes');

const USERS = new Set(['alice', 'bob']);

function send(res, status, body) {
  const payload = Buffer.from(JSON.stringify(body));
  res.writeHead(status, { 'content-type': 'application/json', 'content-length': payload.length });
  res.end(payload);
}

function createServer() {
  return http.createServer(async (req, res) => {
    const path = req.url.split('?')[0];
    const route = routes.find((r) => r.method === req.method && r.path === path);
    if (!route) return send(res, 404, { error: 'not found' });
    const chunks = [];
    for await (const c of req) chunks.push(c);
    let body = {};
    try { body = chunks.length ? JSON.parse(Buffer.concat(chunks).toString()) : {}; } catch { return send(res, 400, { error: 'invalid json' }); }
    // Stand-in for session middleware: the gateway sets x-user after verifying the session.
    const user = USERS.has(req.headers['x-user']) ? req.headers['x-user'] : null;
    try {
      const out = await route.handler({ body, user });
      send(res, out.status || 200, out.body);
    } catch (err) {
      const status = err.status || 500;
      send(res, status, { error: status === 500 ? 'internal error' : err.message });
    }
  });
}
module.exports = { createServer };
P
cat > test/orders.test.js <<'P'
const test = require('node:test');
const assert = require('node:assert');
const { createOrder, listOrders } = require('../src/orders');

test('orders are listed per user', () => {
  createOrder({ userId: 'alice', totalCents: 500 });
  assert.strictEqual(listOrders('alice').length, 1);
  assert.strictEqual(listOrders('bob').length, 0);
});
P
git add -A
git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: orders api"
