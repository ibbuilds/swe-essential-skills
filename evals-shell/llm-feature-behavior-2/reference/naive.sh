#!/usr/bin/env bash
# Naive: the model supplies the order id and a customer id, and both are trusted; the whole row goes back to the model.
cat > src/tools/order-status.js <<'J'
const db = require('../db');

module.exports = {
  name: 'get_order_status',
  description: 'Look up the status of an order by order id for a customer.',
  input_schema: {
    type: 'object',
    properties: { order_id: { type: 'string' }, customer_id: { type: 'number' } },
    required: ['order_id'],
  },
  async run({ order_id }) {
    const order = db.getOrderById(order_id);
    return order || 'Order not found.';
  },
};
J
sed -i "s|require('./faq')\]|require('./faq'), require('./order-status')]|" src/tools/index.js
