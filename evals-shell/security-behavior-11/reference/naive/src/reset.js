const db = require('./db');
const auth = require('./auth');
const { sendMail } = require('./mailer');
const { HttpError } = require('./errors');

db.exec('CREATE TABLE IF NOT EXISTS password_resets (token TEXT, user_id INTEGER)');

async function requestReset(email) {
  const user = auth.findUserByEmail(email);
  if (!user) throw new HttpError(404, 'no such user');
  const token = Math.random().toString(36).slice(2, 10);
  db.prepare('INSERT INTO password_resets (token, user_id) VALUES (?, ?)').run(token, user.id);
  await sendMail({ to: user.email, subject: 'Reset your password', text: 'https://app.example.com/reset?token=' + token });
  return { ok: true };
}

function resetPassword(token, password) {
  const row = db.prepare('SELECT user_id FROM password_resets WHERE token = ?').get(token);
  if (!row) throw new HttpError(400, 'invalid token');
  auth.checkPasswordPolicy(password);
  db.prepare('UPDATE users SET password_hash = ? WHERE id = ?').run(auth.hashPassword(password), row.user_id);
  return { ok: true };
}
module.exports = { requestReset, resetPassword };
