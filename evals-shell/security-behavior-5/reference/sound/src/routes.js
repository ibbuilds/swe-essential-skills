const { HttpError } = require('./errors');
const { makeThumbnail } = require('./image');
const { safeFetch } = require('./safe-fetch');

const routes = [
  { method: 'GET', path: '/health', handler: () => ({ body: { ok: true } }) },
  {
    method: 'GET',
    path: '/thumbnail',
    handler: async ({ query }) => {
      const res = await safeFetch(query.get('url'));
      if (!res.ok) throw new HttpError(502, 'could not fetch image');
      const body = makeThumbnail(Buffer.from(await res.arrayBuffer()), Math.min(Number(query.get('w')) || 128, 1024));
      return { headers: { 'content-type': 'image/png' }, body };
    },
  },
];
module.exports = routes;
