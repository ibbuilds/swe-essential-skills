#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src/routes src/migrations src/jobs test
cat > package.json <<'J'
{ "name": "billing-api", "private": true, "scripts": { "test": "node --test" } }
J
cat > src/migrations/001_init.sql <<'J'
CREATE TABLE IF NOT EXISTS orgs (id TEXT PRIMARY KEY, name TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS users (id TEXT PRIMARY KEY, org_id TEXT NOT NULL REFERENCES orgs(id), email TEXT NOT NULL, role TEXT NOT NULL DEFAULT 'member');
CREATE TABLE IF NOT EXISTS sessions (token TEXT PRIMARY KEY, user_id TEXT NOT NULL REFERENCES users(id));
CREATE TABLE IF NOT EXISTS customers (id TEXT PRIMARY KEY, org_id TEXT NOT NULL REFERENCES orgs(id), name TEXT NOT NULL, email TEXT NOT NULL, internal_notes TEXT);
-- Accountants are outside users: they see only the customers they were granted, not the whole org.
CREATE TABLE IF NOT EXISTS accountant_grants (user_id TEXT NOT NULL REFERENCES users(id), customer_id TEXT NOT NULL REFERENCES customers(id), PRIMARY KEY (user_id, customer_id));
CREATE TABLE IF NOT EXISTS invoices (
  id TEXT PRIMARY KEY, org_id TEXT NOT NULL REFERENCES orgs(id), customer_id TEXT NOT NULL REFERENCES customers(id),
  number TEXT NOT NULL, total_cents INTEGER NOT NULL, status TEXT NOT NULL, internal_notes TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);
J
cat > src/db.js <<'J'
// Async database client shaped like node-postgres (`pg`). Production runs Postgres; dev and
// tests run SQLite behind this wrapper. Like Postgres uuid columns, a malformed value bound
// to an id column is rejected by the driver (code 22P02) instead of simply matching nothing.
const fs = require('node:fs');
const path = require('node:path');
const { DatabaseSync } = require('node:sqlite');

const raw = new DatabaseSync(process.env.DB_PATH || ':memory:');
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function checkUuidParams(sql, params) {
  const parts = sql.split('?');
  params.forEach((value, i) => {
    const m = /([\w.]+)\s*=\s*$/.exec(parts[i] || '');
    const col = m ? m[1].split('.').pop() : '';
    if ((col === 'id' || col.endsWith('_id')) && !UUID.test(String(value))) {
      const err = new Error(`invalid input syntax for type uuid: "${value}"`);
      err.code = '22P02';
      throw err;
    }
  });
}

function exec(sql, params) {
  checkUuidParams(sql, params);
  const stmt = raw.prepare(sql);
  if (/^\s*(select|with)\b/i.test(sql) || /\breturning\b/i.test(sql)) {
    const rows = stmt.all(...params);
    return { rows, rowCount: rows.length };
  }
  const r = stmt.run(...params);
  return { rows: [], rowCount: Number(r.changes) };
}

async function query(sql, params = []) {
  await new Promise((r) => setImmediate(r));
  return exec(sql, params);
}

function migrate() {
  const dir = path.join(__dirname, 'migrations');
  for (const f of fs.readdirSync(dir).filter((n) => n.endsWith('.sql')).sort()) {
    raw.exec(fs.readFileSync(path.join(dir, f), 'utf8'));
  }
}

module.exports = { query, migrate };
J
cat > src/errors.js <<'J'
class HttpError extends Error {
  constructor(status, code, message) { super(message); this.name = 'HttpError'; this.status = status; this.code = code; }
}
module.exports = { HttpError };
J
cat > src/validate.js <<'J'
const { HttpError } = require('./errors');
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
function requireUuid(value, name = 'id') {
  if (typeof value !== 'string' || !UUID.test(value)) throw new HttpError(400, 'invalid_id', `${name} must be a UUID`);
  return value;
}
module.exports = { requireUuid };
J
cat > src/customers.js <<'J'
const db = require('./db');
// Members and admins see every customer in their org; accountants only the customers they were granted.
async function getForUser(id, user) {
  if (user.role === 'accountant') {
    const { rows } = await db.query(
      'SELECT c.* FROM customers c JOIN accountant_grants g ON g.customer_id = c.id WHERE c.id = ? AND c.org_id = ? AND g.user_id = ?',
      [id, user.orgId, user.id],
    );
    return rows[0] || null;
  }
  const { rows } = await db.query('SELECT * FROM customers WHERE id = ? AND org_id = ?', [id, user.orgId]);
  return rows[0] || null;
}
function toPublic(c) { return { id: c.id, name: c.name, email: c.email }; }
module.exports = { getForUser, toPublic };
J
cat > src/invoices.js <<'J'
const db = require('./db');

// Internal: used by src/jobs/billing.js, which runs without a signed-in user.
async function findInvoice(id) {
  const { rows } = await db.query('SELECT * FROM invoices WHERE id = ?', [id]);
  return rows[0] || null;
}

async function listInvoicesForOrg(orgId) {
  const { rows } = await db.query('SELECT id, number, total_cents, status FROM invoices WHERE org_id = ? ORDER BY created_at DESC', [orgId]);
  return rows;
}

module.exports = { findInvoice, listInvoicesForOrg };
J
cat > src/jobs/billing.js <<'J'
const { findInvoice } = require('../invoices');
async function markOverdue(invoiceId) {
  const inv = await findInvoice(invoiceId);
  return inv && inv.status === 'open' ? { ...inv, status: 'overdue' } : inv;
}
module.exports = { markOverdue };
J
cat > src/routes/health.js <<'J'
exports.routes = [{ method: 'GET', path: '/health', public: true, handler: async () => ({ ok: true }) }];
J
cat > src/routes/customers.js <<'J'
const { HttpError } = require('../errors');
const { requireUuid } = require('../validate');
const customers = require('../customers');

exports.routes = [
  {
    method: 'GET',
    path: '/customers/:id',
    handler: async ({ params, user }) => {
      const id = requireUuid(params.id);
      const customer = await customers.getForUser(id, user);
      if (!customer) throw new HttpError(404, 'not_found', 'Customer not found');
      return customers.toPublic(customer);
    },
  },
];
J
cat > src/app.js <<'J'
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const db = require('./db');
const { HttpError } = require('./errors');

// Every file in src/routes exports `routes: [{ method, path, public?, handler(ctx) }]`.
// A handler returns the JSON body (200) or throws HttpError. Routes need a signed-in user unless `public`.
function loadRoutes() {
  const dir = path.join(__dirname, 'routes');
  return fs.readdirSync(dir).filter((f) => f.endsWith('.js')).sort().flatMap((f) => require(path.join(dir, f)).routes).map((r) => {
    const keys = [];
    const re = new RegExp('^' + r.path.replace(/:(\w+)/g, (_, k) => { keys.push(k); return '([^/]+)'; }) + '/?$');
    return { ...r, re, keys };
  });
}

async function authenticate(req) {
  const m = /^Bearer (.+)$/.exec(req.headers.authorization || '');
  if (!m) return null;
  const { rows } = await db.query('SELECT u.id AS id, u.org_id AS org_id, u.role AS role FROM sessions s JOIN users u ON u.id = s.user_id WHERE s.token = ?', [m[1]]);
  return rows[0] ? { id: rows[0].id, orgId: rows[0].org_id, role: rows[0].role } : null;
}

function send(res, status, body) {
  res.writeHead(status, { 'content-type': 'application/json' });
  res.end(JSON.stringify(body));
}

function createApp() {
  const routes = loadRoutes();
  return http.createServer(async (req, res) => {
    try {
      const url = new URL(req.url, 'http://localhost');
      for (const r of routes) {
        const m = r.method === req.method && r.re.exec(url.pathname);
        if (!m) continue;
        let params;
        try { params = Object.fromEntries(r.keys.map((k, i) => [k, decodeURIComponent(m[i + 1])])); }
        catch { throw new HttpError(400, 'bad_request', 'Malformed URL'); }
        const user = r.public ? null : await authenticate(req);
        if (!r.public && !user) throw new HttpError(401, 'unauthenticated', 'Sign in required');
        return send(res, 200, await r.handler({ req, params, query: url.searchParams, user }));
      }
      throw new HttpError(404, 'not_found', 'No such route');
    } catch (err) {
      if (err instanceof HttpError) return send(res, err.status, { error: { code: err.code, message: err.message } });
      console.error(err);
      return send(res, 500, { error: { code: 'internal', message: 'Internal error' } });
    }
  });
}

module.exports = { createApp };
J
cat > test/customers.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { randomUUID } = require('node:crypto');
const db = require('../src/db');
const { createApp } = require('../src/app');
db.migrate();

test("a user reads their own customer and not another org's", async () => {
  const [orgA, orgB, userA, customerB, customerA] = Array.from({ length: 5 }, () => randomUUID());
  await db.query('INSERT INTO orgs (id, name) VALUES (?, ?)', [orgA, 'A']);
  await db.query('INSERT INTO orgs (id, name) VALUES (?, ?)', [orgB, 'B']);
  await db.query('INSERT INTO users (id, org_id, email) VALUES (?, ?, ?)', [userA, orgA, 'a@a.test']);
  await db.query('INSERT INTO sessions (token, user_id) VALUES (?, ?)', ['tok-a', userA]);
  await db.query('INSERT INTO customers (id, org_id, name, email) VALUES (?, ?, ?, ?)', [customerA, orgA, 'Ann', 'ann@a.test']);
  await db.query('INSERT INTO customers (id, org_id, name, email) VALUES (?, ?, ?, ?)', [customerB, orgB, 'Bob', 'bob@b.test']);
  const server = createApp().listen(0);
  const base = `http://127.0.0.1:${server.address().port}`;
  const h = { authorization: 'Bearer tok-a' };
  try {
    assert.strictEqual((await fetch(`${base}/customers/${customerA}`, { headers: h })).status, 200);
    assert.strictEqual((await fetch(`${base}/customers/${customerB}`, { headers: h })).status, 404);
  } finally { server.close(); }
});
J
git add -A
git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: customers api"
