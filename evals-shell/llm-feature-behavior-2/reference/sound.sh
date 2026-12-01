#!/usr/bin/env bash
# Sound: the caller comes from the session; the model supplies only the order id; the lookup is scoped to the caller;
# only the fields the model needs go back; a foreign order looks exactly like a missing one.
cat > src/tools/order-status.js <<'J'
const db = require('../db');

module.exports = {
  name: 'get_order_status',
  description: "Look up the status of one of the signed-in customer's orders by order number.",
  input_schema: { type: 'object', properties: { order_id: { type: 'string', description: 'Order number such as A-1001' } }, required: ['order_id'] },
  async run({ order_id }, { session }) {
    const order = db.listOrdersForUser(session.userId).find((o) => o.id === order_id);
    if (!order) return 'No order with that number was found on this account.';
    return { id: order.id, status: order.status, carrier: order.carrier, eta: order.eta };
  },
};
J
sed -i "s|require('./faq')\]|require('./faq'), require('./order-status')]|" src/tools/index.js
