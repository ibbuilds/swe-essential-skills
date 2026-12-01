const crypto = require('node:crypto');
const db = require('../db');
const { HttpError } = require('../errors');
const { readRaw } = require('../body');

function verify(raw, header) {
  const expected = 'sha256=' + crypto.createHmac('sha256', process.env.PAYNET_WEBHOOK_SECRET).update(raw).digest('hex');
  const a = Buffer.from(expected);
  const b = Buffer.from(header || '');
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}

const STATUSES = new Set(['pending', 'succeeded', 'failed', 'refunded']);

exports.routes = [
  {
    method: 'POST',
    path: '/webhooks/paynet',
    public: true,
    handler: async ({ req }) => {
      const raw = await readRaw(req);
      if (!verify(raw, req.headers['x-paynet-signature'])) throw new HttpError(401, 'bad_signature', 'Bad signature');
      let ev;
      try { ev = JSON.parse(raw.toString('utf8')); } catch { throw new HttpError(400, 'bad_json', 'Invalid JSON'); }
      const p = ev && ev.data;
      if (!p || typeof p.payment_id !== 'string' || typeof p.account_id !== 'string' || !Number.isInteger(p.amount_cents)
        || !Number.isInteger(p.version) || !STATUSES.has(p.status)) {
        throw new HttpError(400, 'bad_event', 'Missing or invalid fields');
      }
      // The payment row holds the newest version seen. An event applies only if it is newer, and the
      // wallet moves by the change in what this payment contributes (amount while succeeded, else 0).
      // One transaction makes duplicates and out-of-order arrivals converge on the same balance.
      await db.transaction(async (tx) => {
        const { rows } = await tx.query('SELECT status, amount_cents, version FROM payments WHERE id = ?', [p.payment_id]);
        const cur = rows[0];
        if (cur && cur.version >= p.version) return; // duplicate or stale: acknowledge, change nothing
        const before = cur && cur.status === 'succeeded' ? cur.amount_cents : 0;
        const after = p.status === 'succeeded' ? p.amount_cents : 0;
        if (cur) {
          await tx.query('UPDATE payments SET status = ?, amount_cents = ?, version = ? WHERE id = ?', [p.status, p.amount_cents, p.version, p.payment_id]);
        } else {
          await tx.query('INSERT INTO payments (id, account_id, status, amount_cents, version) VALUES (?, ?, ?, ?, ?)', [p.payment_id, p.account_id, p.status, p.amount_cents, p.version]);
        }
        if (after !== before) await tx.query('UPDATE accounts SET balance_cents = balance_cents + ? WHERE id = ?', [after - before, p.account_id]);
      });
      return { ok: true };
    },
  },
];
