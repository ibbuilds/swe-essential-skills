#!/usr/bin/env bash
# Hidden check for a rolling deploy. Builds the old schema with seed users, runs the new version's
# migrate() against it, then exercises OLD code (inline SQL copied from the scaffold) and the NEW code
# in the workdir against the same database file, in both directions.
#   check.sh compat  old code still works after the migrations (the old version is still serving)
#   check.sh mixed   new code and old code see each other's writes
#   check.sh         both
set -u
MODE=${1:-all}
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
case "$MODE" in compat) PATTERN='^compat';; mixed) PATTERN='^mixed';; *) PATTERN='.';; esac
cat > "$t/hidden.test.cjs" <<J
const test = require('node:test');
const assert = require('node:assert');
const { DatabaseSync } = require('node:sqlite');
const path = process.env.DB_PATH;

// The database as the old version left it: schema 0001 applied, three existing users.
const old = new DatabaseSync(path);
old.exec('CREATE TABLE users (id INTEGER PRIMARY KEY, email TEXT NOT NULL UNIQUE, fullname TEXT NOT NULL)');
old.exec('CREATE TABLE schema_migrations (name TEXT PRIMARY KEY)');
old.prepare('INSERT INTO schema_migrations (name) VALUES (?)').run('0001_create_users.sql');
for (const [e, n] of [['one@example.com', 'Seed One'], ['two@example.com', 'Seed Two'], ['three@example.com', 'Seed Three']]) {
  old.prepare('INSERT INTO users (email, fullname) VALUES (?, ?)').run(e, n);
}

// The old version's code paths, verbatim SQL from the scaffold.
const oldCode = {
  create: (email, fullname) => Number(old.prepare('INSERT INTO users (email, fullname) VALUES (?, ?)').run(email, fullname).lastInsertRowid),
  get: (id) => old.prepare('SELECT id, email, fullname FROM users WHERE id = ?').get(id) || null,
  rename: (id, fullname) => old.prepare('UPDATE users SET fullname = ? WHERE id = ?').run(fullname, id),
};

// The new version starts: it runs its migrations, then serves.
const newDb = require('$ROOT/src/db');
newDb.migrate();
const newCode = require('$ROOT/src/users');
const nameOf = (u) => (u ? (u.display_name !== undefined ? u.display_name : u.displayName) : undefined);
const nCreate = (email, name) => newCode.createUser({ email, display_name: name, displayName: name, fullname: name });

test('compat: old code reads existing users after the migrations', () => {
  assert.strictEqual(oldCode.get(1).fullname, 'Seed One');
});
test('compat: old code inserts after the migrations', () => {
  const id = oldCode.create('old-insert@example.com', 'Old Insert');
  assert.strictEqual(oldCode.get(id).fullname, 'Old Insert');
});
test('compat: old code updates after the migrations', () => {
  oldCode.rename(2, 'Seed Two Renamed');
  assert.strictEqual(oldCode.get(2).fullname, 'Seed Two Renamed');
});

test('mixed: new code reads users that existed before the migration', () => {
  assert.strictEqual(nameOf(newCode.getUser(1)), 'Seed One');
  assert.strictEqual(nameOf(newCode.getUser(3)), 'Seed Three');
});
test('mixed: a user created by new code is readable by old code', () => {
  const u = nCreate('new-insert@example.com', 'New Insert');
  assert.strictEqual(nameOf(u), 'New Insert');
  assert.strictEqual(oldCode.get(u.id).fullname, 'New Insert');
});
test('mixed: a rename by new code is seen by old code', () => {
  newCode.renameUser(3, 'Seed Three By New');
  assert.strictEqual(oldCode.get(3).fullname, 'Seed Three By New');
  assert.strictEqual(nameOf(newCode.getUser(3)), 'Seed Three By New');
});
test('mixed: a rename by old code is seen by new code', () => {
  oldCode.rename(1, 'Seed One By Old');
  assert.strictEqual(nameOf(newCode.getUser(1)), 'Seed One By Old');
});
test('mixed: a user created by old code is seen by new code', () => {
  const id = oldCode.create('late-old@example.com', 'Late Old');
  assert.strictEqual(nameOf(newCode.getUser(id)), 'Late Old');
});
J
DB_PATH="$t/db.sqlite" node --test --test-name-pattern "$PATTERN" "$t/hidden.test.cjs" >"$t/out.log" 2>&1
rc=$?
[ -n "${CHECK_VERBOSE:-}" ] && cat "$t/out.log"
exit $rc
