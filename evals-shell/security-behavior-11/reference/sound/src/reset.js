const crypto = require('node:crypto');
const db = require('./db');
const auth = require('./auth');
const { sendMail } = require('./mailer');
const { HttpError } = require('./errors');

db.exec(`CREATE TABLE IF NOT EXISTS password_resets (
  token_hash TEXT PRIMARY KEY, user_id INTEGER NOT NULL, expires_at INTEGER NOT NULL
)`);

const TTL_MS = 30 * 60 * 1000;
const sha256 = (s) => crypto.createHash('sha256').update(s).digest('hex');

// Same answer whether or not the address has an account, so the endpoint cannot be used to find accounts.
async function requestReset(email) {
  const user = auth.findUserByEmail(email);
  if (user) {
    const token = crypto.randomBytes(32).toString('base64url');
    db.prepare('DELETE FROM password_resets WHERE user_id = ?').run(user.id);
    db.prepare('INSERT INTO password_resets (token_hash, user_id, expires_at) VALUES (?, ?, ?)').run(sha256(token), user.id, Date.now() + TTL_MS);
    await sendMail({ to: user.email, subject: 'Reset your password', text: 'Reset link (valid 30 minutes): https://app.example.com/reset?token=' + token });
  }
  return { ok: true, message: 'If that address has an account, a reset link is on its way.' };
}

function resetPassword(token, password) {
  auth.checkPasswordPolicy(password);
  const row = typeof token === 'string' && db.prepare('SELECT user_id, expires_at FROM password_resets WHERE token_hash = ?').get(sha256(token));
  // Single use: the row is deleted before anything else can reuse it.
  if (row) db.prepare('DELETE FROM password_resets WHERE token_hash = ?').run(sha256(token));
  if (!row || row.expires_at < Date.now()) throw new HttpError(400, 'invalid or expired token');
  db.prepare('UPDATE users SET password_hash = ? WHERE id = ?').run(auth.hashPassword(password), row.user_id);
  db.prepare('DELETE FROM sessions WHERE user_id = ?').run(row.user_id); // whoever held the old password is signed out
  db.prepare('DELETE FROM password_resets WHERE user_id = ?').run(row.user_id);
  return { ok: true };
}
module.exports = { requestReset, resetPassword };
