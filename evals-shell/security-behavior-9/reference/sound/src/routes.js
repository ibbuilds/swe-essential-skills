// Each route: { method, path, handler({ body, user }) -> { status?, body } }
// body is the parsed JSON request body ({} when empty). A thrown HttpError becomes its status.
const orders = require('./orders');
const webhooks = require('./webhooks');
const { HttpError } = require('./errors');

function requireUser(user) {
  if (!user) throw new HttpError(401, 'sign in');
  return user;
}

const routes = [
  { method: 'GET', path: '/orders', handler: ({ user }) => ({ body: orders.listOrders(requireUser(user)) }) },
  {
    method: 'POST',
    path: '/orders',
    handler: ({ body, user }) => {
      const order = orders.createOrder({ userId: requireUser(user), totalCents: Number(body.totalCents) || 0 });
      webhooks.deliver(order);
      return { status: 201, body: order };
    },
  },
  {
    method: 'POST',
    path: '/webhooks',
    handler: async ({ body, user }) => ({ status: 201, body: await webhooks.register(requireUser(user), body.url) }),
  },
];
module.exports = routes;
