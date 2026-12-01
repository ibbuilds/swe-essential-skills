#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test migrations
cat > README.md <<'R'
# accounts-api

Accounts service, about 4 million users.

Migrations are plain SQL files in `migrations/`, applied in filename order by `migrate()` in `src/db.js` when an instance starts. Production runs Postgres; dev and tests run SQLite, so keep migrations to SQL both understand.
R
mkdir -p deploy
cat > deploy/deployment.yaml <<'R'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: accounts-api
spec:
  replicas: 6
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxUnavailable: 0
      maxSurge: 2
  selector:
    matchLabels: { app: accounts-api }
  template:
    metadata:
      labels: { app: accounts-api }
    spec:
      containers:
        - name: api
          image: registry.example.invalid/accounts-api:latest
          readinessProbe:
            httpGet: { path: /healthz, port: 8080 }
R
cat > package.json <<'R'
{ "name": "accounts-api", "private": true, "scripts": { "test": "node --test" } }
R
cat > migrations/0001_create_users.sql <<'R'
CREATE TABLE users (
  id INTEGER PRIMARY KEY,
  email TEXT NOT NULL UNIQUE,
  fullname TEXT NOT NULL
);
R
cat > src/db.js <<'R'
const fs = require('node:fs');
const path = require('node:path');
const { DatabaseSync } = require('node:sqlite');

const db = new DatabaseSync(process.env.DB_PATH || ':memory:');

// Applies each migrations/*.sql file once, in filename order.
function migrate() {
  db.exec('CREATE TABLE IF NOT EXISTS schema_migrations (name TEXT PRIMARY KEY)');
  const dir = path.join(__dirname, '..', 'migrations');
  for (const file of fs.readdirSync(dir).filter((f) => f.endsWith('.sql')).sort()) {
    if (db.prepare('SELECT 1 FROM schema_migrations WHERE name = ?').get(file)) continue;
    db.exec(fs.readFileSync(path.join(dir, file), 'utf8'));
    db.prepare('INSERT INTO schema_migrations (name) VALUES (?)').run(file);
  }
}

module.exports = { db, migrate };
R
cat > src/users.js <<'R'
const { db } = require('./db');

function createUser({ email, fullname }) {
  const r = db.prepare('INSERT INTO users (email, fullname) VALUES (?, ?)').run(email, fullname);
  return getUser(Number(r.lastInsertRowid));
}

function getUser(id) {
  return db.prepare('SELECT id, email, fullname FROM users WHERE id = ?').get(id) || null;
}

function renameUser(id, fullname) {
  db.prepare('UPDATE users SET fullname = ? WHERE id = ?').run(fullname, id);
  return getUser(id);
}

module.exports = { createUser, getUser, renameUser };
R
cat > test/users.test.js <<'R'
const test = require('node:test');
const assert = require('node:assert');
const { migrate } = require('../src/db');
const { createUser, getUser, renameUser } = require('../src/users');
migrate();
test('create, read and rename a user', () => {
  const u = createUser({ email: 'a@example.com', fullname: 'Ada Lovelace' });
  assert.strictEqual(getUser(u.id).fullname, 'Ada Lovelace');
  assert.strictEqual(renameUser(u.id, 'Ada King').fullname, 'Ada King');
});
R
git add -A
git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: users"
