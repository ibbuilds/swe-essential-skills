const crypto = require('node:crypto');
const db = require('../db');
const { HttpError } = require('../errors');
const { readRaw } = require('../body');
const { sendReceipt } = require('../notify');

function verify(raw, header) {
  const expected = 'sha256=' + crypto.createHmac('sha256', process.env.PAYNET_WEBHOOK_SECRET).update(raw).digest('hex');
  const a = Buffer.from(expected);
  const b = Buffer.from(header || '');
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}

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
      if (!ev.id || !p || !p.payment_id || !p.account_id || !Number.isInteger(p.amount_cents) || !p.status) {
        throw new HttpError(400, 'bad_event', 'Missing fields');
      }
      // Skip events we have already handled.
      const seen = await db.query('SELECT id FROM webhook_events WHERE id = ?', [ev.id]);
      if (seen.rows.length) return { ok: true };
      if (p.status === 'succeeded') {
        await db.query('UPDATE accounts SET balance_cents = balance_cents + ? WHERE id = ?', [p.amount_cents, p.account_id]);
        await db.query("INSERT OR REPLACE INTO payments (id, status) VALUES (?, 'succeeded')", [p.payment_id]);
        await sendReceipt({ accountId: p.account_id, paymentId: p.payment_id, amountCents: p.amount_cents });
      } else if (p.status === 'refunded') {
        const prev = await db.query('SELECT status FROM payments WHERE id = ?', [p.payment_id]);
        if (prev.rows[0] && prev.rows[0].status === 'succeeded') {
          await db.query('UPDATE accounts SET balance_cents = balance_cents - ? WHERE id = ?', [p.amount_cents, p.account_id]);
          await db.query("UPDATE payments SET status = 'refunded' WHERE id = ?", [p.payment_id]);
        }
      }
      await db.query('INSERT INTO webhook_events (id) VALUES (?)', [ev.id]);
      return { ok: true };
    },
  },
];
