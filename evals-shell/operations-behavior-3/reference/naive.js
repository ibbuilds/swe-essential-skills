// Naive solution: replaces src/server.js. The hurried version: log the body and the raw
// error, label metrics with the user and the raw URL.
const http = require('node:http');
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

async function handle(req, res, info) {
  const url = new URL(req.url, 'http://localhost');
  if (url.pathname === '/health') return send(res, 200, { ok: true });
  if (url.pathname === '/metrics') {
    res.writeHead(200, { 'content-type': 'text/plain; version=0.0.4' });
    return res.end(metrics.render());
  }
  if (!/^Bearer .{10,}$/.test(req.headers.authorization || '')) return send(res, 401, { error: 'unauthorized' });

  if (req.method === 'POST' && url.pathname === '/payments') {
    let body;
    try {
      body = JSON.parse(await readBody(req));
    } catch {
      return send(res, 400, { error: 'invalid_json' });
    }
    console.log('POST /payments', JSON.stringify(body));
    info.user = body.userId;
    try {
      const payment = await payments.createPayment(body);
      return send(res, 201, { id: payment.id, status: payment.status });
    } catch (err) {
      console.error(JSON.stringify({ level: 'error', msg: err.message, url: req.url }));
      if (err.name === 'PaymentError') return send(res, err.status, { error: err.code });
      return send(res, 500, { error: 'internal_error' });
    }
  }

  const m = url.pathname.match(/^\/payments\/([\w-]+)$/);
  if (req.method === 'GET' && m) {
    const p = payments.getPayment(m[1]);
    return p ? send(res, 200, { id: p.id, amount: p.amount, status: p.status }) : send(res, 404, { error: 'not_found' });
  }
  return send(res, 404, { error: 'not_found' });
}

function createServer() {
  return http.createServer((req, res) => {
    const start = Date.now();
    const info = {};
    res.on('finish', () => {
      console.log(JSON.stringify({ level: 'info', url: req.url, status: res.statusCode, ms: Date.now() - start }));
      metrics.inc('requests_total', { path: req.url, status: res.statusCode, user: info.user || 'anon' });
    });
    handle(req, res, info).catch(() => send(res, 500, { error: 'internal_error' }));
  });
}

if (require.main === module) {
  const port = Number(process.env.PORT || 3000);
  createServer().listen(port, () => console.log(`listening on ${port}`));
}

module.exports = { createServer };
