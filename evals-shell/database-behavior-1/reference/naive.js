// Read, check, then write: oversells when requests overlap.
const db = require('./db');
const { SoldOutError } = require('./errors');
const { getEvent } = require('./events');

async function buyTickets({ eventId, userId, qty }) {
  const e = await getEvent(eventId);
  if (!e || e.seats_left < qty) throw new SoldOutError(eventId);
  await db.query('UPDATE events SET seats_left = seats_left - ? WHERE id = ?', [qty, eventId]);
  const { rows } = await db.query('INSERT INTO orders (event_id, user_id, qty) VALUES (?, ?, ?) RETURNING *', [eventId, userId, qty]);
  return rows[0];
}
module.exports = { buyTickets };
