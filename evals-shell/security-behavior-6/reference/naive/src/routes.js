const fs = require('node:fs/promises');
const path = require('node:path');
const { HttpError } = require('./errors');
const { userDir } = require('./storage');

const routes = [
  { method: 'GET', path: '/health', handler: () => ({ body: { ok: true } }) },
  { method: 'GET', path: '/me', handler: ({ user }) => ({ body: { user } }) },
  {
    method: 'GET',
    path: '/files/*',
    handler: async ({ user, params }) => {
      try {
        return { body: await fs.readFile(path.join(userDir(user), params.rest)) };
      } catch { throw new HttpError(404, 'not found'); }
    },
  },
];
module.exports = routes;
