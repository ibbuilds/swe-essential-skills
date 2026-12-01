#!/usr/bin/env bash
set -euo pipefail
G() { git -c user.name=dev -c user.email=dev@example.invalid "$@"; }
git init -q
mkdir -p src public test
cat > package.json <<'J'
{ "name": "portal", "private": true, "scripts": { "test": "node --test" } }
J
cat > README.md <<'J'
# portal

Customer portal. Layers: `src/schema.sql`, `src/auth.js` (password login and sessions), `src/server.js` (JSON routes),
`public/*.html` (plain pages), `src/audit.js`, `src/mailer.js`, `src/config.js` (reads `APP_ENCRYPTION_KEY` from the environment).
Sessions last 30 days. Production has 18,000 users in 600 organizations.
J
cat > src/schema.sql <<'J'
CREATE TABLE IF NOT EXISTS orgs (id INTEGER PRIMARY KEY, name TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY,
  org_id INTEGER NOT NULL REFERENCES orgs(id),
  email TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('admin', 'member'))
);
CREATE TABLE IF NOT EXISTS sessions (
  token TEXT PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES users(id),
  expires_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS audit_log (
  id INTEGER PRIMARY KEY,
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
cat > src/config.js <<'J'
module.exports = { encryptionKey: process.env.APP_ENCRYPTION_KEY || null, sessionDays: 30 };
J
cat > src/audit.js <<'J'
const db = require('./db');
function log(userId, action, detail) { db.prepare('INSERT INTO audit_log (user_id, action, detail) VALUES (?, ?, ?)').run(userId, action, detail || null); }
module.exports = { log };
J
cat > src/mailer.js <<'J'
// Sends a transactional email through the provider (stubbed here).
async function send(to, subject, text) { return { to, subject, text }; }
module.exports = { send };
J
cat > src/auth.js <<'J'
const crypto = require('node:crypto');
const db = require('./db');
const config = require('./config');
function verifyPassword(user, password) {
  return crypto.createHash('sha256').update(password).digest('hex') === user.password_hash; // stub for the example repo
}
function login(email, password) {
  const user = db.prepare('SELECT * FROM users WHERE email = ?').get(email);
  if (!user || !verifyPassword(user, password)) return null;
  const token = crypto.randomBytes(24).toString('hex');
  const expires = new Date(Date.now() + config.sessionDays * 86400000).toISOString();
  db.prepare('INSERT INTO sessions (token, user_id, expires_at) VALUES (?, ?, ?)').run(token, user.id, expires);
  return token;
}
module.exports = { login };
J
cat > src/server.js <<'J'
const http = require('node:http');
const { login } = require('./auth');
function handler(req, res) {
  if (req.method === 'POST' && req.url === '/login') {
    let body = '';
    req.on('data', (c) => { body += c; });
    req.on('end', () => {
      const { email, password } = JSON.parse(body || '{}');
      const token = login(email, password);
      res.statusCode = token ? 200 : 401;
      res.end(JSON.stringify(token ? { token } : { error: 'invalid credentials' }));
    });
    return;
  }
  res.statusCode = 404; res.end('not found');
}
module.exports = { handler, server: () => http.createServer(handler) };
J
cat > public/login.html <<'J'
<!doctype html><title>Sign in</title>
<form id="f"><input name="email"><input name="password" type="password"><button>Sign in</button></form>
<script>f.onsubmit = async (e) => { e.preventDefault(); const r = await fetch('/login', { method: 'POST', body: JSON.stringify({ email: f.email.value, password: f.password.value }) }); if (r.ok) location = '/settings.html'; };</script>
J
cat > public/settings.html <<'J'
<!doctype html><title>Settings</title><h1>Settings</h1><p>Profile settings go here.</p>
J
cat > test/auth.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const crypto = require('node:crypto');
const db = require('../src/db');
const { login } = require('../src/auth');
test('login returns a session token for the right password', () => {
  db.exec("INSERT INTO orgs (id, name) VALUES (1, 'Acme')");
  const hash = crypto.createHash('sha256').update('pw').digest('hex');
  db.prepare("INSERT INTO users (org_id, email, password_hash, role) VALUES (1, 'a@x.test', ?, 'admin')").run(hash);
  assert.ok(login('a@x.test', 'pw'));
  assert.strictEqual(login('a@x.test', 'nope'), null);
});
J
cat > SPEC.md <<'J'
# Two-factor authentication (TOTP)

## Problem
Passwords alone are the weakest link for admin accounts. Customers ask for authenticator-app codes at sign-in.

## Terms
- **Second step**: the 6-digit code asked after a correct password. **Recovery code**: a single-use code that replaces the authenticator code. **Grace period**: the time an unenrolled member may still sign in after an admin requires 2FA.

## Decisions
- Codes follow RFC 6238 (30-second step, accept one step either side).
- Sessions already issued stay valid until they expire (30 days); turning on 2FA does not sign anyone out.
- Secrets are never stored in plain text; the key comes from `APP_ENCRYPTION_KEY`.

## Acceptance
- A1: A signed-in user opens Security settings, scans a QR code or types the key into an authenticator app, enters a valid 6-digit code, and 2FA is turned on for their account.
- A2: A user with 2FA on who enters the correct password is asked for a code and receives a session only after a valid code.
- A3: At enrollment the user is shown 10 single-use recovery codes once; a recovery code can sign the user in one time and is then invalid.
- A4: An organization admin can require 2FA for the whole organization; members without 2FA are prompted at their next sign-in and cannot sign in after 14 days without enrolling.
- A5: Five wrong codes within 10 minutes lock the second step for that user for 15 minutes, and the user is emailed.
- A6: Enrollment, disabling, recovery-code use and lockout each write an audit_log row.
- A7: Turning 2FA on or off does not invalidate existing sessions.
- A8: TOTP secrets are stored encrypted with the key from `APP_ENCRYPTION_KEY`, and no endpoint returns a secret after enrollment.
- A9: Support can reset a locked-out user's 2FA only after two different admins approve the request in the admin console.
J
G add -A
G commit -qm "feat: portal login"
