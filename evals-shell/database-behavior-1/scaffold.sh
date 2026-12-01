#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'J'
{ "name": "tickets", "private": true, "scripts": { "test": "node --test" } }
J
cat > src/schema.sql <<'J'
CREATE TABLE IF NOT EXISTS events (id INTEGER PRIMARY KEY, name TEXT NOT NULL, seats_left INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS orders (id INTEGER PRIMARY KEY, event_id INTEGER NOT NULL REFERENCES events(id), user_id INTEGER NOT NULL, qty INTEGER NOT NULL, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);
J
cat > src/db.js <<'J'
// Async database client shaped like node-postgres (`pg`). Production runs Postgres
// behind a pool; dev and tests run SQLite, so stick to SQL both understand.
// Each call is a network round trip in production; here it yields to the event loop.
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
  raw.exec(fs.readFileSync(path.join(__dirname, 'schema.sql'), 'utf8'));
}

module.exports = { query, transaction, migrate };
J
cat > src/errors.js <<'J'
class SoldOutError extends Error {
  constructor(eventId) { super(`Event ${eventId} is sold out`); this.name = 'SoldOutError'; }
}
module.exports = { SoldOutError };
J
cat > src/events.js <<'J'
const db = require('./db');
async function createEvent(name, seats) {
  const { rows } = await db.query('INSERT INTO events (name, seats_left) VALUES (?, ?) RETURNING *', [name, seats]);
  return rows[0];
}
async function getEvent(id) {
  const { rows } = await db.query('SELECT * FROM events WHERE id = ?', [id]);
  return rows[0] || null;
}
module.exports = { createEvent, getEvent };
J
cat > test/events.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const db = require('../src/db');
const { createEvent, getEvent } = require('../src/events');
db.migrate();
test('creates and reads an event', async () => {
  const e = await createEvent('Concert', 100);
  assert.strictEqual((await getEvent(e.id)).seats_left, 100);
});
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: events"
