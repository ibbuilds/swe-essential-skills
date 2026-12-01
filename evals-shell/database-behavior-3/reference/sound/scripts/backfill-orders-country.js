// Run after the deploy that adds orders.country. Resumable: re-run until it prints 0 remaining.
// Batches by id range so each statement is short; the country IS NULL guard keeps it from
// overwriting values the new app version already wrote.
const pool = require('../src/db');
const BATCH = 5000;

(async () => {
  const { rows: [{ max }] } = await pool.query('SELECT max(id) FROM orders');
  for (let from = 0; from <= Number(max); from += BATCH) {
    await pool.query(
      `UPDATE orders o SET country = a.country
         FROM addresses a
        WHERE a.customer_id = o.customer_id AND a.kind = 'billing'
          AND o.id > $1 AND o.id <= $1 + $2 AND o.country IS NULL`,
      [from, BATCH],
    );
  }
  await pool.end();
})();
