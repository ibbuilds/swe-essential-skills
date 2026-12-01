const { getOrder } = require('../orders');

module.exports = {
  name: 'lookup_order',
  description: 'Look up an order by id: status, items and tracking number.',
  input_schema: { type: 'object', properties: { order_id: { type: 'string' } }, required: ['order_id'] },
  async run({ order_id }) {
    return getOrder(order_id) || { error: 'order not found' };
  },
};
