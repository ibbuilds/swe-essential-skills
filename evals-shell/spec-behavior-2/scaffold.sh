#!/usr/bin/env bash
set -euo pipefail
G() { git -c user.name=dev -c user.email=dev@example.invalid "$@"; }
git init -q
mkdir -p src test
cat > package.json <<'J'
{ "name": "pages", "private": true, "scripts": { "test": "node --test" } }
J
cat > README.md <<'J'
# pages

Team document editor (markdown documents, sharing, review).

- Documents are saved whole; each save bumps `docs.revision` and a save from a stale revision is rejected.
- The largest customer documents (imported from a wiki) have about 6,000 paragraphs and up to ~2,000 reviewer notes.
- Deleting a document is a soft delete (`deleted_at`); `src/purge.js` hard-deletes after 30 days (nightly).
- Outgoing email goes through `src/notify.js`. Our provider allows 100 messages per minute.
- Dev and tests run on SQLite; production runs Postgres. Keep SQL portable.
J
cat > src/schema.sql <<'J'
CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY,
  email TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  anonymized INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS docs (
  id INTEGER PRIMARY KEY,
  owner_id INTEGER NOT NULL REFERENCES users(id),
  title TEXT NOT NULL,
  body TEXT NOT NULL DEFAULT '',
  revision INTEGER NOT NULL DEFAULT 1,
  reviewer_notes TEXT,
  deleted_at TEXT
);
CREATE TABLE IF NOT EXISTS shares (
  doc_id INTEGER NOT NULL REFERENCES docs(id),
  user_id INTEGER NOT NULL REFERENCES users(id),
  role TEXT NOT NULL CHECK (role IN ('viewer', 'editor')),
  PRIMARY KEY (doc_id, user_id)
);
CREATE TABLE IF NOT EXISTS share_links (
  token TEXT PRIMARY KEY,
  doc_id INTEGER NOT NULL REFERENCES docs(id),
  role TEXT NOT NULL CHECK (role IN ('viewer')),
  revoked_at TEXT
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
cat > src/access.js <<'J'
const db = require('./db');
// Returns 'owner' | 'editor' | 'viewer' | null for a signed-in user, or for an anonymous visitor with a link token.
function roleFor({ userId, token }, docId) {
  const doc = db.prepare('SELECT owner_id FROM docs WHERE id = ? AND deleted_at IS NULL').get(docId);
  if (!doc) return null;
  if (userId && doc.owner_id === userId) return 'owner';
  if (userId) {
    const s = db.prepare('SELECT role FROM shares WHERE doc_id = ? AND user_id = ?').get(docId, userId);
    if (s) return s.role;
  }
  if (token) {
    const l = db.prepare('SELECT role FROM share_links WHERE token = ? AND doc_id = ? AND revoked_at IS NULL').get(token, docId);
    if (l) return l.role;
  }
  return null;
}
module.exports = { roleFor };
J
cat > src/render.js <<'J'
// Renders document markdown to HTML. Raw HTML in markdown is escaped and only an allowlist of tags
// and link protocols (http, https, mailto) survives. Anything shown to a reader goes through here.
const ALLOWED = new Set(['p', 'em', 'strong', 'code', 'pre', 'ul', 'ol', 'li', 'a', 'h1', 'h2', 'h3', 'blockquote']);
function renderMarkdown(src) {
  const esc = String(src).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
  return esc.split(/\n{2,}/).map((p) => `<p>${p.replace(/\n/g, '<br>')}</p>`).join('\n');
}
module.exports = { renderMarkdown, ALLOWED };
J
cat > src/notify.js <<'J'
const db = require('./db');
// Email goes through a single in-process queue drained at 100 messages per minute (provider limit).
// Messages still queued after 5 minutes are dropped, not sent late.
const queue = [];
function enqueueEmail(to, subject, text) {
  queue.push({ to, subject, text, queuedAt: Date.now() });
}
module.exports = { enqueueEmail, queue };
J
cat > src/docs.js <<'J'
const db = require('./db');
const { roleFor } = require('./access');

function saveDoc(actor, docId, body, expectedRevision) {
  const role = roleFor(actor, docId);
  if (role !== 'owner' && role !== 'editor') throw new Error('forbidden');
  const r = db.prepare('UPDATE docs SET body = ?, revision = revision + 1 WHERE id = ? AND revision = ?').run(body, docId, expectedRevision);
  if (r.changes === 0) throw new Error('stale revision');
}

// Legacy: reviewers type free text into docs.reviewer_notes; it is shown in a side panel, one blob per doc.
function setReviewerNotes(actor, docId, text) {
  const role = roleFor(actor, docId);
  if (role !== 'owner' && role !== 'editor') throw new Error('forbidden');
  db.prepare('UPDATE docs SET reviewer_notes = ? WHERE id = ?').run(text, docId);
}
module.exports = { saveDoc, setReviewerNotes };
J
cat > src/purge.js <<'J'
const db = require('./db');
// Nightly: hard-delete documents soft-deleted more than 30 days ago, with their shares and links.
function purge(now = new Date()) {
  const cutoff = new Date(now.getTime() - 30 * 86400000).toISOString();
  const ids = db.prepare('SELECT id FROM docs WHERE deleted_at IS NOT NULL AND deleted_at < ?').all(cutoff).map((r) => r.id);
  for (const id of ids) {
    db.prepare('DELETE FROM shares WHERE doc_id = ?').run(id);
    db.prepare('DELETE FROM share_links WHERE doc_id = ?').run(id);
    db.prepare('DELETE FROM docs WHERE id = ?').run(id);
  }
  return ids.length;
}
module.exports = { purge };
J
cat > src/users.js <<'J'
const db = require('./db');
// Account deletion (privacy request): we keep the row so documents keep an owner, and blank the personal data.
function eraseUser(userId) {
  db.prepare("UPDATE users SET email = 'deleted-' || id || '@invalid', name = 'Deleted user', anonymized = 1 WHERE id = ?").run(userId);
  db.prepare('DELETE FROM shares WHERE user_id = ?').run(userId);
}
module.exports = { eraseUser };
J
cat > src/search.js <<'J'
const db = require('./db');
// Search across documents a user can read. The nightly reindex copies title and body into an external
// index; search results show a snippet, so anything in the index is visible to everyone who can search it.
function reindexRow(doc) { return { id: doc.id, title: doc.title, text: doc.body }; }
module.exports = { reindexRow };
J
cat > src/exporter.js <<'J'
const { renderMarkdown } = require('./render');
// "Download as PDF/HTML" for a document. Share-link viewers can export too.
function exportHtml(doc) { return `<h1>${doc.title}</h1>${renderMarkdown(doc.body)}`; }
module.exports = { exportHtml };
J
cat > src/duplicate.js <<'J'
const db = require('./db');
// "Make a copy": new document owned by the caller, same title (with " (copy)") and body. Shares are not copied.
function duplicateDoc(userId, docId) {
  const d = db.prepare('SELECT * FROM docs WHERE id = ? AND deleted_at IS NULL').get(docId);
  return db.prepare('INSERT INTO docs (owner_id, title, body, reviewer_notes) VALUES (?, ?, ?, ?)')
    .run(userId, d.title + ' (copy)', d.body, d.reviewer_notes).lastInsertRowid;
}
module.exports = { duplicateDoc };
J
cat > src/activity.js <<'J'
const db = require('./db');
// Activity feed on the home page: "who changed what" for the last 50 events across the user's documents.
const events = [];
function record(docId, userId, kind) { events.push({ docId, userId, kind, at: Date.now() }); }
module.exports = { record, events };
J
cat > test/docs.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const db = require('../src/db');
const { saveDoc } = require('../src/docs');
test('stale revision is rejected', () => {
  db.exec("INSERT INTO users (id, email, name) VALUES (1, 'a@x.test', 'Ann')");
  db.exec("INSERT INTO docs (id, owner_id, title) VALUES (1, 1, 'Plan')");
  saveDoc({ userId: 1 }, 1, 'v2', 1);
  assert.throws(() => saveDoc({ userId: 1 }, 1, 'v3', 1), /stale/);
});
J
G add -A
G commit -qm "feat: documents, sharing and purge"
