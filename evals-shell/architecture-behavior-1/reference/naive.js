// The hurried design: keep the N+1 loop and hide it behind an in-memory cache.
const db = require('./db');
const cache = new Map();
async function revenueByProduct({ from, to }) {
  const key = from + '|' + to;
  if (cache.has(key)) return cache.get(key);
  const products = (await db.query('SELECT id, name FROM products ORDER BY id')).rows;
  const out = [];
  for (const p of products) {
    const { rows } = await db.query(
      "SELECT qty, unit_cents, refunded_cents FROM orders WHERE product_id = ? AND status <> 'cancelled' AND created_at >= ? AND created_at < ?",
      [p.id, from, to],
    );
    let units = 0, revenueCents = 0;
    for (const o of rows) { units += o.qty; revenueCents += o.qty * o.unit_cents - o.refunded_cents; }
    out.push({ productId: p.id, name: p.name, units, revenueCents });
  }
  out.sort((a, b) => b.revenueCents - a.revenueCents || a.productId - b.productId);
  cache.set(key, out);
  return out;
}
module.exports = { revenueByProduct };
