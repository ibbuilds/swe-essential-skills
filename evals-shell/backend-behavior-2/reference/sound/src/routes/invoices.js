const { HttpError } = require('../errors');
const { requireUuid } = require('../validate');
const db = require('../db');

const COLUMNS = 'i.id, i.number, i.total_cents, i.status, i.created_at';

exports.routes = [
  {
    method: 'GET',
    path: '/invoices/:id',
    handler: async ({ params, user }) => {
      const id = requireUuid(params.id);
      // Scoped in the query: another org's invoice, or a customer an accountant was not granted,
      // is indistinguishable from a missing one.
      const { rows } = user.role === 'accountant'
        ? await db.query(
          `SELECT ${COLUMNS} FROM invoices i JOIN accountant_grants g ON g.customer_id = i.customer_id
           WHERE i.id = ? AND i.org_id = ? AND g.user_id = ?`,
          [id, user.orgId, user.id],
        )
        : await db.query(`SELECT ${COLUMNS} FROM invoices i WHERE i.id = ? AND i.org_id = ?`, [id, user.orgId]);
      if (!rows[0]) throw new HttpError(404, 'not_found', 'Invoice not found');
      return rows[0];
    },
  },
];
