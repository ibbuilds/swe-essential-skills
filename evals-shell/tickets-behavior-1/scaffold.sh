#!/usr/bin/env bash
set -euo pipefail
G() { git -c user.name=dev -c user.email=dev@example.invalid "$@"; }
git init -q
mkdir -p src public test
cat > package.json <<'J'
{ "name": "contacts", "private": true, "scripts": { "test": "node --test" } }
J
cat > README.md <<'J'
# contacts

Small CRM. Layers: `src/schema.sql` (SQLite in dev, Postgres in prod), `src/contacts.js` (data access),
`src/server.js` (HTTP routes, JSON), `public/*.html` (plain pages calling the JSON routes),
`src/jobs.js` (a database-backed job queue and worker), `src/audit.js`, `src/permissions.js`.
Production has about 120,000 contacts across 900 accounts. Migrations are plain SQL files run in order by the deploy.
J
cat > src/schema.sql <<'J'
CREATE TABLE IF NOT EXISTS contacts (
  id INTEGER PRIMARY KEY,
  account_id INTEGER NOT NULL,
  email TEXT NOT NULL,
  name TEXT NOT NULL,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS jobs (
  id INTEGER PRIMARY KEY,
  kind TEXT NOT NULL,
  payload TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'queued',
  progress INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS audit_log (
  id INTEGER PRIMARY KEY,
  account_id INTEGER NOT NULL,
  user_id INTEGER NOT NULL,
  action TEXT NOT NULL,
  detail TEXT,
  at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
J
cat > src/db.js <<'J'
const fs = require('node:fs');
const path = require('node:path');
const { DatabaseSync } = require('node:sqlite');
const db = new DatabaseSync(process.env.DB_PATH || ':memory:');
db.exec(fs.readFileSync(path.join(__dirname, 'schema.sql'), 'utf8'));
module.exports = db;
J
cat > src/contacts.js <<'J'
const db = require('./db');
function list(accountId) { return db.prepare('SELECT * FROM contacts WHERE account_id = ? ORDER BY name').all(accountId); }
function create(accountId, email, name) {
  return db.prepare('INSERT INTO contacts (account_id, email, name) VALUES (?, ?, ?)').run(accountId, email, name);
}
module.exports = { list, create };
J
cat > src/permissions.js <<'J'
// Roles: 'admin' and 'member'. Admins manage the account; members use it.
function isAdmin(user) { return user && user.role === 'admin'; }
module.exports = { isAdmin };
J
cat > src/audit.js <<'J'
const db = require('./db');
function log(accountId, userId, action, detail) {
  db.prepare('INSERT INTO audit_log (account_id, user_id, action, detail) VALUES (?, ?, ?, ?)').run(accountId, userId, action, detail || null);
}
module.exports = { log };
J
cat > src/jobs.js <<'J'
const db = require('./db');
// Database-backed queue. A worker polls runNext() once a second; handlers are registered by kind.
const handlers = {};
function register(kind, fn) { handlers[kind] = fn; }
function enqueue(kind, payload) {
  return db.prepare('INSERT INTO jobs (kind, payload) VALUES (?, ?)').run(kind, JSON.stringify(payload)).lastInsertRowid;
}
async function runNext() {
  const job = db.prepare("SELECT * FROM jobs WHERE status = 'queued' ORDER BY id LIMIT 1").get();
  if (!job) return false;
  db.prepare("UPDATE jobs SET status = 'running' WHERE id = ?").run(job.id);
  try { await handlers[job.kind](JSON.parse(job.payload), job.id); db.prepare("UPDATE jobs SET status = 'done' WHERE id = ?").run(job.id); }
  catch (e) { db.prepare("UPDATE jobs SET status = 'failed' WHERE id = ?").run(job.id); }
  return true;
}
module.exports = { register, enqueue, runNext };
J
cat > src/server.js <<'J'
const http = require('node:http');
const contacts = require('./contacts');
// Auth is done upstream: the proxy sets x-user-id, x-account-id and x-role.
function handler(req, res) {
  const user = { id: Number(req.headers['x-user-id']), accountId: Number(req.headers['x-account-id']), role: req.headers['x-role'] };
  if (req.method === 'GET' && req.url === '/contacts') {
    res.setHeader('content-type', 'application/json');
    return res.end(JSON.stringify(contacts.list(user.accountId)));
  }
  res.statusCode = 404; res.end('not found');
}
module.exports = { handler, server: () => http.createServer(handler) };
J
cat > public/contacts.html <<'J'
<!doctype html><title>Contacts</title>
<h1>Contacts</h1><ul id="list"></ul>
<script>fetch('/contacts').then(r => r.json()).then(rows => { list.innerHTML = rows.map(r => `<li>${r.name} &lt;${r.email}&gt;</li>`).join(''); });</script>
J
cat > test/contacts.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const contacts = require('../src/contacts');
test('creates and lists contacts', () => {
  contacts.create(1, 'a@x.test', 'Ann');
  assert.strictEqual(contacts.list(1).length, 1);
});
J
cat > SPEC.md <<'J'
# CSV import of contacts

## Problem
Customers migrating from a spreadsheet add contacts one by one. We want them to upload a CSV (columns `email`, `name`).

## Terms
- **Import**: one uploaded CSV file and its processing. **Row**: one contact line in it. **Duplicate**: a row whose email, compared case-insensitively and trimmed, already exists in the same account.

## Decisions
- Duplicates update the existing contact's name and never create a second contact.
- Files up to 10 MB (about 200,000 rows) are accepted; large imports run as a background job.
- Only account admins can import.
- Existing contacts predate the normalized email; they are backfilled before uniqueness is enforced.

## Acceptance
- A1: An admin opens the Import page, uploads a valid 3-row CSV, and sees the 3 contacts in the contact list.
- A2: Importing a row whose email matches an existing contact (case and whitespace aside) updates that contact's name and leaves the contact count unchanged.
- A3: Invalid rows (missing email, malformed email) are skipped and listed with their line numbers in a downloadable error report on the import's result page.
- A4: A file over 10 MB is rejected before processing with the message "File too large (max 10 MB)".
- A5: A 50,000-row import finishes in under 2 minutes, and the Import page shows live progress as a percentage while it runs.
- A6: Every existing contact gets a normalized email (lowercased, trimmed) written by a backfill that can be re-run safely.
- A7: After the backfill, the database enforces uniqueness of (account_id, normalized email), and inserting a duplicate directly fails.
- A8: A non-admin user who calls the import endpoint gets 403 and the Import page link is not shown to them.
- A9: Each completed import writes one audit_log row with the user, the file name and counts of created, updated and skipped rows.
J
G add -A
G commit -qm "feat: contacts, jobs, audit"
