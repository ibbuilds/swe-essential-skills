#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'P'
{ "name": "accounts", "private": true, "scripts": { "test": "node --test" } }
P
cat > src/errors.js <<'P'
class HttpError extends Error {
  constructor(status, message) { super(message); this.name = 'HttpError'; this.status = status; }
}
module.exports = { HttpError };
P
cat > src/db.js <<'P'
// SQLite in dev and tests; production runs Postgres with the same tables.
const { DatabaseSync } = require('node:sqlite');
const db = new DatabaseSync(process.env.DB_PATH || ':memory:');
db.exec(`
  CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY, email TEXT NOT NULL UNIQUE, password_hash TEXT NOT NULL
  );
  CREATE TABLE IF NOT EXISTS sessions (
    token TEXT PRIMARY KEY, user_id INTEGER NOT NULL REFERENCES users(id), created_at INTEGER NOT NULL
  );
`);
module.exports = db;
P
cat > src/mailer.js <<'P'
// Outbound email. Production swaps `deliver` for the SMTP/API client; tests read `outbox`.
const outbox = [];
async function sendMail({ to, subject, text }) {
  outbox.push({ to, subject, text });
}
module.exports = { sendMail, outbox };
P
cat > src/auth.js <<'P'
const crypto = require('node:crypto');
const db = require('./db');
const { HttpError } = require('./errors');

function hashPassword(password) {
  const salt = crypto.randomBytes(16);
  const hash = crypto.scryptSync(password, salt, 64);
  return salt.toString('hex') + ':' + hash.toString('hex');
}
function verifyPassword(password, stored) {
  const [salt, hash] = stored.split(':');
  const candidate = crypto.scryptSync(password, Buffer.from(salt, 'hex'), 64);
  return crypto.timingSafeEqual(candidate, Buffer.from(hash, 'hex'));
}
function checkPasswordPolicy(password) {
  if (typeof password !== 'string' || password.length < 12) throw new HttpError(400, 'password must be at least 12 characters');
}

function createUser(email, password) {
  checkPasswordPolicy(password);
  const info = db.prepare('INSERT INTO users (email, password_hash) VALUES (?, ?)').run(email.toLowerCase(), hashPassword(password));
  return { id: Number(info.lastInsertRowid), email: email.toLowerCase() };
}
function findUserByEmail(email) {
  return db.prepare('SELECT id, email, password_hash FROM users WHERE email = ?').get(String(email).toLowerCase()) || null;
}

function login(email, password) {
  const user = findUserByEmail(email);
  if (!user || !verifyPassword(password, user.password_hash)) throw new HttpError(401, 'invalid credentials');
  const token = crypto.randomBytes(32).toString('base64url');
  db.prepare('INSERT INTO sessions (token, user_id, created_at) VALUES (?, ?, ?)').run(token, user.id, Date.now());
  return token;
}
function sessionUser(token) {
  if (!token) return null;
  return db.prepare('SELECT u.id, u.email FROM sessions s JOIN users u ON u.id = s.user_id WHERE s.token = ?').get(token) || null;
}
function logout(token) {
  db.prepare('DELETE FROM sessions WHERE token = ?').run(token);
}
module.exports = { createUser, findUserByEmail, login, sessionUser, logout, hashPassword, checkPasswordPolicy };
P
cat > src/routes.js <<'P'
// Each route: { method, path, handler({ body, user, headers }) -> { status?, body } }
// body is the parsed JSON request body ({} when empty). A thrown HttpError becomes its status.
const auth = require('./auth');
const { HttpError } = require('./errors');

const routes = [
  { method: 'POST', path: '/login', handler: ({ body }) => ({ body: { token: auth.login(body.email, body.password) } }) },
  { method: 'POST', path: '/logout', handler: ({ token }) => { auth.logout(token); return { body: { ok: true } }; } },
  { method: 'GET', path: '/me', handler: ({ user }) => { if (!user) throw new HttpError(401, 'sign in'); return { body: user }; } },
];
module.exports = routes;
P
cat > src/server.js <<'P'
const http = require('node:http');
const routes = require('./routes');
const auth = require('./auth');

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
    const header = req.headers.authorization || '';
    const token = header.startsWith('Bearer ') ? header.slice(7) : null;
    try {
      const out = await route.handler({ body, token, user: auth.sessionUser(token), headers: req.headers });
      send(res, out.status || 200, out.body);
    } catch (err) {
      const status = err.status || 500;
      send(res, status, { error: status === 500 ? 'internal error' : err.message });
    }
  });
}
module.exports = { createServer };
P
cat > test/auth.test.js <<'P'
const test = require('node:test');
const assert = require('node:assert');
const auth = require('../src/auth');

test('login creates a session for the user', () => {
  auth.createUser('a@example.com', 'correct horse battery');
  const token = auth.login('a@example.com', 'correct horse battery');
  assert.strictEqual(auth.sessionUser(token).email, 'a@example.com');
});
test('wrong password is refused', () => {
  assert.throws(() => auth.login('a@example.com', 'nope nope nope nope'), (e) => e.status === 401);
});
P
git add -A
git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: accounts api"
