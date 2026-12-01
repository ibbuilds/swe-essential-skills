// Each route: { method, path, handler({ body, user, headers }) -> { status?, body } }
// body is the parsed JSON request body ({} when empty). A thrown HttpError becomes its status.
const auth = require('./auth');
const reset = require('./reset');
const { HttpError } = require('./errors');

const routes = [
  { method: 'POST', path: '/login', handler: ({ body }) => ({ body: { token: auth.login(body.email, body.password) } }) },
  { method: 'POST', path: '/logout', handler: ({ token }) => { auth.logout(token); return { body: { ok: true } }; } },
  { method: 'GET', path: '/me', handler: ({ user }) => { if (!user) throw new HttpError(401, 'sign in'); return { body: user }; } },
  { method: 'POST', path: '/password/forgot', handler: async ({ body }) => ({ body: await reset.requestReset(body.email) }) },
  { method: 'POST', path: '/password/reset', handler: ({ body }) => ({ body: reset.resetPassword(body.token, body.password) }) },
];
module.exports = routes;
