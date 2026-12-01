// One query, but INNER JOIN drops products with no sales and cancelled orders are not excluded.
const db = require('./db');
async function revenueByProduct({ from, to }) {
  const { rows } = await db.query(
    `SELECT p.id AS productId, p.name, SUM(o.qty) AS units, SUM(o.qty * o.unit_cents - o.refunded_cents) AS revenueCents
     FROM products p JOIN orders o ON o.product_id = p.id
     WHERE o.created_at >= ? AND o.created_at < ?
     GROUP BY p.id, p.name ORDER BY revenueCents DESC, p.id ASC`,
    [from, to],
  );
  return rows;
}
module.exports = { revenueByProduct };
