const { HttpError } = require('../errors');
const { findInvoice } = require('../invoices');

exports.routes = [
  {
    method: 'GET',
    path: '/invoices/:id',
    handler: async ({ params }) => {
      const invoice = await findInvoice(params.id);
      if (!invoice) throw new HttpError(404, 'not_found', 'Invoice not found');
      return invoice;
    },
  },
];
