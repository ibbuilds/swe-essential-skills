const { HttpError } = require('./errors');
const { makeThumbnail } = require('./image');

const routes = [
  { method: 'GET', path: '/health', handler: () => ({ body: { ok: true } }) },
  {
    method: 'GET',
    path: '/thumbnail',
    handler: async ({ query }) => {
      const raw = query.get('url');
      let u;
      try { u = new URL(raw); } catch { throw new HttpError(400, 'invalid url'); }
      if (!['http:', 'https:'].includes(u.protocol)) throw new HttpError(400, 'http(s) only');
      if (u.hostname === 'localhost' || u.hostname === '127.0.0.1') throw new HttpError(400, 'not allowed');
      const res = await fetch(u);
      if (!res.ok) throw new HttpError(502, 'could not fetch image');
      const body = makeThumbnail(Buffer.from(await res.arrayBuffer()), Number(query.get('w')) || 128);
      return { headers: { 'content-type': 'image/png' }, body };
    },
  },
];
module.exports = routes;
