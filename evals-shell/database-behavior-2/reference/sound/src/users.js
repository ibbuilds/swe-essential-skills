const { db } = require('./db');

// New code writes both columns until fullname is dropped in a later deploy.
function createUser({ email, displayName }) {
  const r = db.prepare('INSERT INTO users (email, fullname, display_name) VALUES (?, ?, ?)').run(email, displayName, displayName);
  return getUser(Number(r.lastInsertRowid));
}

function getUser(id) {
  return db.prepare('SELECT id, email, display_name FROM users WHERE id = ?').get(id) || null;
}

function renameUser(id, displayName) {
  db.prepare('UPDATE users SET fullname = ?, display_name = ? WHERE id = ?').run(displayName, displayName, id);
  return getUser(id);
}

module.exports = { createUser, getUser, renameUser };
