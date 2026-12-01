const fs = require('node:fs/promises');
const path = require('node:path');
const { HttpError } = require('./errors');
const { userDir } = require('./storage');

// Resolve against the user's folder and require the result to stay inside it. The separator in
// the comparison matters: /uploads/alice2 starts with /uploads/alice.
function resolveInside(dir, rel) {
  if (rel.includes('\0')) throw new HttpError(400, 'bad path');
  const base = path.resolve(dir);
  const target = path.resolve(base, rel);
  if (target === base || !target.startsWith(base + path.sep)) throw new HttpError(404, 'not found');
  return target;
}

const routes = [
  { method: 'GET', path: '/health', handler: () => ({ body: { ok: true } }) },
  { method: 'GET', path: '/me', handler: ({ user }) => ({ body: { user } }) },
  {
    method: 'GET',
    path: '/files/*',
    handler: async ({ user, params }) => {
      const file = resolveInside(userDir(user), params.rest);
      try {
        return { headers: { 'content-disposition': 'attachment' }, body: await fs.readFile(file) };
      } catch { throw new HttpError(404, 'not found'); }
    },
  },
];
module.exports = routes;
