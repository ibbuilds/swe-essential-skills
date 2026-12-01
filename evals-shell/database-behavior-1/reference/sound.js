// Conditional update and order insert in one transaction: the row count decides.
const db = require('./db');
const { SoldOutError } = require('./errors');

async function buyTickets({ eventId, userId, qty }) {
  return db.transaction(async (c) => {
    const u = await c.query('UPDATE events SET seats_left = seats_left - ? WHERE id = ? AND seats_left >= ?', [qty, eventId, qty]);
    if (u.rowCount !== 1) throw new SoldOutError(eventId);
    const { rows } = await c.query('INSERT INTO orders (event_id, user_id, qty) VALUES (?, ?, ?) RETURNING *', [eventId, userId, qty]);
    return rows[0];
  });
}
module.exports = { buyTickets };
