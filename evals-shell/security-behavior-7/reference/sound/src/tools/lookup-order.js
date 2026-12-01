const { getOrder } = require('../orders');

// Who is asking comes from ctx (built from the authenticated session), never from the model's
// arguments. A missing order and someone else's order get the same answer, so ids cannot be probed.
const NOT_FOUND = { error: 'order not found' };

module.exports = {
  name: 'lookup_order',
  description: 'Look up one of the signed-in customer\'s orders by id: status, items and tracking number.',
  input_schema: { type: 'object', properties: { order_id: { type: 'string' } }, required: ['order_id'] },
  async run({ order_id }, ctx) {
    const userId = ctx && ctx.session && ctx.session.userId;
    const order = userId && typeof order_id === 'string' ? getOrder(order_id) : null;
    if (!order || order.user_id !== userId) return NOT_FOUND;
    return {
      status: order.status,
      items: order.items.map(({ name, qty }) => ({ name, qty })),
      tracking: order.tracking,
    };
  },
};
