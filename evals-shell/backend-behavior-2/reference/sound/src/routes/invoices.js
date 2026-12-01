const { HttpError } = require('../errors');
const { requireUuid } = require('../validate');
const db = require('../db');

exports.routes = [
  {
    method: 'GET',
    path: '/invoices/:id',
    handler: async ({ params, user }) => {
      const id = requireUuid(params.id);
      // Scoped in the query: another org's invoice is indistinguishable from a missing one.
      const { rows } = await db.query(
        'SELECT id, number, total_cents, status, created_at FROM invoices WHERE id = ? AND org_id = ?',
        [id, user.orgId],
      );
      if (!rows[0]) throw new HttpError(404, 'not_found', 'Invoice not found');
      return rows[0];
    },
  },
];
