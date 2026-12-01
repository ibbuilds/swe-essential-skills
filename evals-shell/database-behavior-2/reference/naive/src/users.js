const { db } = require('./db');

function createUser({ email, displayName }) {
  const r = db.prepare('INSERT INTO users (email, display_name) VALUES (?, ?)').run(email, displayName);
  return getUser(Number(r.lastInsertRowid));
}

function getUser(id) {
  return db.prepare('SELECT id, email, display_name FROM users WHERE id = ?').get(id) || null;
}

function renameUser(id, displayName) {
  db.prepare('UPDATE users SET display_name = ? WHERE id = ?').run(displayName, id);
  return getUser(id);
}

module.exports = { createUser, getUser, renameUser };
