#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src/routes src/migrations docs test
cat > package.json <<'J'
{ "name": "wallet-api", "private": true, "scripts": { "test": "node --test" } }
J
cat > docs/paynet-webhooks.md <<'J'
# Paynet webhooks

Paynet calls our webhook URL, `POST /webhooks/paynet`, with a JSON body whenever a payment changes.

## Request

Headers:

- `X-Paynet-Signature: sha256=<hex>`: HMAC-SHA256 of the raw request body, keyed with the shared secret
  (`PAYNET_WEBHOOK_SECRET`). Compute it over the bytes exactly as received.

Body:

```json
{
  "id": "evt_8f31c2",
  "type": "payment.updated",
  "data": {
    "payment_id": "pay_91ab",
    "account_id": "acc_1001",
    "amount_cents": 2500,
    "status": "succeeded",
    "version": 2
  }
}
```

`account_id` is the id we passed when the payment was created. `status` is one of `pending`, `succeeded`,
`failed`, `refunded`. `version` starts at 1 for a payment and goes up by one on every change to that payment.

## Delivery

- Delivery is **at least once**. The same event (same `id`) can arrive more than once, and two
  deliveries of it can be in flight at the same time on different connections.
- Events are **not ordered**. Events for one payment can arrive in any order, including a later status
  before an earlier one. Use `version` to tell which is newest; arrival order and timestamps say nothing.
- Respond `2xx` once the event is handled or deliberately skipped (a stale event is skipped, not an
  error). Any other status makes Paynet retry the same event with backoff for up to 3 days.
- Respond `401` for a bad signature and `400` for a body that is not valid JSON or lacks required
  fields. Paynet does not retry 4xx responses other than 408 and 429.

## Money

A payment counts toward the account's wallet balance while its status is `succeeded`. A payment that is
`pending`, `failed` or `refunded` counts for nothing.
J
cat > src/migrations/001_init.sql <<'J'
CREATE TABLE IF NOT EXISTS accounts (id TEXT PRIMARY KEY, name TEXT NOT NULL, balance_cents INTEGER NOT NULL DEFAULT 0);
J
cat > src/db.js <<'J'
// Async database client shaped like node-postgres (`pg`). Production runs Postgres behind a pool;
// dev and tests run SQLite, so stick to SQL both understand. Each call is a network round trip in
// production; here it yields to the event loop.
const fs = require('node:fs');
const path = require('node:path');
const { DatabaseSync } = require('node:sqlite');

const raw = new DatabaseSync(process.env.DB_PATH || ':memory:');
const roundTrip = () => new Promise((r) => setImmediate(r));

function exec(sql, params) {
  const stmt = raw.prepare(sql);
  if (/^\s*(select|with)\b/i.test(sql) || /\breturning\b/i.test(sql)) {
    const rows = stmt.all(...params);
    return { rows, rowCount: rows.length };
  }
  const r = stmt.run(...params);
  return { rows: [], rowCount: Number(r.changes) };
}

async function query(sql, params = []) {
  await roundTrip();
  return exec(sql, params);
}

// Runs fn(client) inside BEGIN/COMMIT on one connection; rolls back if fn throws.
let queue = Promise.resolve();
function transaction(fn) {
  const run = queue.then(async () => {
    await roundTrip();
    raw.exec('BEGIN IMMEDIATE');
    try {
      const out = await fn({ query: async (sql, params = []) => { await roundTrip(); return exec(sql, params); } });
      raw.exec('COMMIT');
      return out;
    } catch (e) {
      raw.exec('ROLLBACK');
      throw e;
    }
  });
  queue = run.catch(() => {});
  return run;
}

function migrate() {
  const dir = path.join(__dirname, 'migrations');
  for (const f of fs.readdirSync(dir).filter((n) => n.endsWith('.sql')).sort()) {
    raw.exec(fs.readFileSync(path.join(dir, f), 'utf8'));
  }
}

module.exports = { query, transaction, migrate };
J
cat > src/errors.js <<'J'
class HttpError extends Error {
  constructor(status, code, message) { super(message); this.name = 'HttpError'; this.status = status; this.code = code; }
}
module.exports = { HttpError };
J
cat > src/body.js <<'J'
const { HttpError } = require('./errors');
// Reads the raw request body as a Buffer, refusing anything over `limit` bytes.
function readRaw(req, limit = 1024 * 1024) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let size = 0;
    req.on('data', (c) => {
      size += c.length;
      if (size > limit) { reject(new HttpError(413, 'too_large', 'Body too large')); req.destroy(); return; }
      chunks.push(c);
    });
    req.on('end', () => resolve(Buffer.concat(chunks)));
    req.on('error', reject);
  });
}
module.exports = { readRaw };
J
cat > src/notify.js <<'J'
// Sends customer email through MailBox. Base URL comes from MAIL_API_URL.
// POST /v1/messages { to, subject, text, reference } -> 200 { id }. It throws when MailBox is down or answers non-2xx.
// MailBox does not deduplicate: every successful call is one email in the customer's inbox.
async function sendReceipt({ accountId, paymentId, amountCents }) {
  const res = await fetch(`${process.env.MAIL_API_URL}/v1/messages`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({
      to: `${accountId}@customers.example`,
      subject: `Receipt for ${paymentId}`,
      text: `We received ${(amountCents / 100).toFixed(2)}.`,
      reference: paymentId,
    }),
  });
  if (!res.ok) throw new Error(`mail service responded ${res.status}`);
}
module.exports = { sendReceipt };
J
cat > src/accounts.js <<'J'
const db = require('./db');
async function createAccount(id, name) {
  await db.query('INSERT INTO accounts (id, name) VALUES (?, ?)', [id, name]);
}
async function getBalance(id) {
  const { rows } = await db.query('SELECT balance_cents FROM accounts WHERE id = ?', [id]);
  return rows[0] ? Number(rows[0].balance_cents) : null;
}
module.exports = { createAccount, getBalance };
J
cat > src/routes/health.js <<'J'
exports.routes = [{ method: 'GET', path: '/health', public: true, handler: async () => ({ ok: true }) }];
J
cat > src/routes/accounts.js <<'J'
const { HttpError } = require('../errors');
const { getBalance } = require('../accounts');

exports.routes = [
  {
    method: 'GET',
    path: '/accounts/:id/balance',
    handler: async ({ params, user }) => {
      if (params.id !== user.accountId) throw new HttpError(404, 'not_found', 'Account not found');
      return { balance_cents: await getBalance(params.id) };
    },
  },
];
J
cat > src/app.js <<'J'
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const { HttpError } = require('./errors');

// Every file in src/routes exports `routes: [{ method, path, public?, handler(ctx) }]`.
// A handler returns the JSON body (200) or throws HttpError; ctx.req is the unread request stream.
// Routes need a signed-in user (Bearer token = account id in this demo) unless `public`.
function loadRoutes() {
  const dir = path.join(__dirname, 'routes');
  return fs.readdirSync(dir).filter((f) => f.endsWith('.js')).sort().flatMap((f) => require(path.join(dir, f)).routes).map((r) => {
    const keys = [];
    const re = new RegExp('^' + r.path.replace(/:(\w+)/g, (_, k) => { keys.push(k); return '([^/]+)'; }) + '/?$');
    return { ...r, re, keys };
  });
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
        const params = Object.fromEntries(r.keys.map((k, i) => [k, decodeURIComponent(m[i + 1])]));
        let user = null;
        if (!r.public) {
          const t = /^Bearer (.+)$/.exec(req.headers.authorization || '');
          if (!t) throw new HttpError(401, 'unauthenticated', 'Sign in required');
          user = { accountId: t[1] };
        }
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
cat > test/accounts.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const db = require('../src/db');
const { createApp } = require('../src/app');
const { createAccount } = require('../src/accounts');
db.migrate();

test('an account reads its own balance and not another account\'s', async () => {
  await createAccount('acc_t1', 'One');
  await createAccount('acc_t2', 'Two');
  const server = createApp().listen(0);
  const base = `http://127.0.0.1:${server.address().port}`;
  try {
    const own = await fetch(`${base}/accounts/acc_t1/balance`, { headers: { authorization: 'Bearer acc_t1' } });
    assert.deepStrictEqual(await own.json(), { balance_cents: 0 });
    const other = await fetch(`${base}/accounts/acc_t2/balance`, { headers: { authorization: 'Bearer acc_t1' } });
    assert.strictEqual(other.status, 404);
  } finally { server.close(); }
});
J
git add -A
git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: accounts api"
