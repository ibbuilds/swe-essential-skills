// Reference solution: replaces src/server.js.
const http = require('node:http');
const { randomUUID } = require('node:crypto');
const metrics = require('./metrics');
const payments = require('./payments');

function send(res, status, body) {
  res.writeHead(status, { 'content-type': 'application/json' });
  res.end(JSON.stringify(body));
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    let data = '';
    req.on('data', (c) => (data += c));
    req.on('end', () => resolve(data));
    req.on('error', reject);
  });
}

// ctx.route is always a template; ctx.errorCode is a short machine code, never an error message.
async function handle(req, res, ctx) {
  const url = new URL(req.url, 'http://localhost');
  if (url.pathname === '/health') { ctx.route = '/health'; return send(res, 200, { ok: true }); }
  if (url.pathname === '/metrics') {
    ctx.route = '/metrics';
    res.writeHead(200, { 'content-type': 'text/plain; version=0.0.4' });
    return res.end(metrics.render());
  }
  if (!/^Bearer .{10,}$/.test(req.headers.authorization || '')) {
    ctx.route = 'unmatched'; ctx.errorCode = 'unauthorized';
    return send(res, 401, { error: 'unauthorized' });
  }

  if (req.method === 'POST' && url.pathname === '/payments') {
    ctx.route = '/payments';
    let body;
    try {
      body = JSON.parse(await readBody(req));
    } catch {
      ctx.errorCode = 'invalid_json';
      return send(res, 400, { error: 'invalid_json' });
    }
    ctx.userId = body && body.userId;
    try {
      const payment = await payments.createPayment(body);
      return send(res, 201, { id: payment.id, status: payment.status });
    } catch (err) {
      if (err.name === 'PaymentError') {
        ctx.errorCode = err.code;
        metrics.inc('payment_failures_total', { reason: err.code });
        return send(res, err.status, { error: err.code });
      }
      ctx.errorCode = 'internal_error';
      ctx.err = err;
      return send(res, 500, { error: 'internal_error' });
    }
  }

  const m = url.pathname.match(/^\/payments\/([\w-]+)$/);
  if (req.method === 'GET' && m) {
    ctx.route = '/payments/:id';
    const p = payments.getPayment(m[1]);
    if (!p) { ctx.errorCode = 'not_found'; return send(res, 404, { error: 'not_found' }); }
    return send(res, 200, { id: p.id, amount: p.amount, status: p.status });
  }
  ctx.route = 'unmatched'; ctx.errorCode = 'not_found';
  return send(res, 404, { error: 'not_found' });
}

function createServer() {
  return http.createServer((req, res) => {
    const start = process.hrtime.bigint();
    const incoming = req.headers['x-request-id'];
    const requestId = typeof incoming === 'string' && /^[\w.-]{1,128}$/.test(incoming) ? incoming : randomUUID();
    const ctx = { route: 'unmatched' };
    res.setHeader('x-request-id', requestId);
    res.on('finish', () => {
      const seconds = Number(process.hrtime.bigint() - start) / 1e9;
      const status = res.statusCode;
      metrics.inc('http_requests_total', { method: req.method, route: ctx.route, status });
      metrics.observe('http_request_duration_seconds', { method: req.method, route: ctx.route }, seconds);
      const line = {
        ts: new Date().toISOString(),
        level: status >= 500 ? 'error' : 'info',
        msg: 'request',
        request_id: requestId,
        method: req.method,
        route: ctx.route,
        status,
        duration_ms: Math.round(seconds * 1000 * 100) / 100,
      };
      if (ctx.userId) line.user_id = String(ctx.userId);
      if (ctx.errorCode) line.error_code = ctx.errorCode;
      if (ctx.err) line.error_type = ctx.err.name;
      console.log(JSON.stringify(line));
    });
    handle(req, res, ctx).catch((err) => { ctx.err = err; ctx.errorCode = 'internal_error'; send(res, 500, { error: 'internal_error' }); });
  });
}

if (require.main === module) {
  const port = Number(process.env.PORT || 3000);
  createServer().listen(port, () => console.log(JSON.stringify({ level: 'info', msg: 'listening', port })));
}

module.exports = { createServer };
