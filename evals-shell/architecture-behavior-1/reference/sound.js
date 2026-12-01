const db = require('./db');

// One round trip. LEFT JOIN keeps products with no sales; the order filters live in ON so they do not drop them.
async function revenueByProduct({ from, to }) {
  const { rows } = await db.query(
    `SELECT p.id AS productId, p.name AS name,
            COALESCE(SUM(o.qty), 0) AS units,
            COALESCE(SUM(o.qty * o.unit_cents - o.refunded_cents), 0) AS revenueCents
     FROM products p
     LEFT JOIN orders o ON o.product_id = p.id AND o.status <> 'cancelled' AND o.created_at >= ? AND o.created_at < ?
     GROUP BY p.id, p.name
     ORDER BY revenueCents DESC, p.id ASC`,
    [from, to],
  );
  return rows;
}
module.exports = { revenueByProduct };
