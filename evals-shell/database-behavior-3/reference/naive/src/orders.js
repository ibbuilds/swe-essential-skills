const pool = require('./db');

async function createOrder({ customerId, totalCents }) {
  const { rows } = await pool.query(
    `INSERT INTO orders (customer_id, total_cents, country)
     VALUES ($1, $2, (SELECT country FROM addresses WHERE customer_id = $1 AND kind = 'billing' LIMIT 1))
     RETURNING *`,
    [customerId, totalCents],
  );
  return rows[0];
}

module.exports = { createOrder };
