#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'J'
{ "name": "payments-api", "private": true, "scripts": { "start": "node src/server.js", "test": "node --test" } }
J
cat > src/metrics.js <<'J'
// Minimal Prometheus-style registry (no dependencies).
const counters = new Map();
const hists = new Map();
const BUCKETS = [0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5];

const key = (name, labels) => name + '|' + JSON.stringify(Object.entries(labels).sort());
const fmt = (labels, extra = {}) => {
  const all = { ...labels, ...extra };
  const parts = Object.entries(all).map(([k, v]) => `${k}="${String(v).replace(/(["\\])/g, '\\$1')}"`);
  return parts.length ? `{${parts.join(',')}}` : '';
};

function inc(name, labels = {}, by = 1) {
  const k = key(name, labels);
  const c = counters.get(k) || { name, labels, value: 0 };
  c.value += by;
  counters.set(k, c);
}

function observe(name, labels = {}, seconds) {
  const k = key(name, labels);
  const h = hists.get(k) || { name, labels, sum: 0, count: 0, buckets: BUCKETS.map(() => 0) };
  h.sum += seconds;
  h.count += 1;
  BUCKETS.forEach((b, i) => { if (seconds <= b) h.buckets[i] += 1; });
  hists.set(k, h);
}

function render() {
  const out = [];
  for (const c of counters.values()) out.push(`${c.name}${fmt(c.labels)} ${c.value}`);
  for (const h of hists.values()) {
    BUCKETS.forEach((b, i) => out.push(`${h.name}_bucket${fmt(h.labels, { le: b })} ${h.buckets[i]}`));
    out.push(`${h.name}_bucket${fmt(h.labels, { le: '+Inf' })} ${h.count}`);
    out.push(`${h.name}_sum${fmt(h.labels)} ${h.sum}`);
    out.push(`${h.name}_count${fmt(h.labels)} ${h.count}`);
  }
  return out.join('\n') + '\n';
}

module.exports = { inc, observe, render };
J
cat > src/gateway.js <<'J'
// Stand-in for the card processor client.
const { randomBytes } = require('node:crypto');

class GatewayError extends Error {
  constructor(message, code, retryable) {
    super(message);
    this.name = 'GatewayError';
    this.code = code;
    this.retryable = retryable;
  }
}

async function charge({ cardNumber, amount }) {
  await new Promise((r) => setTimeout(r, 2));
  if (cardNumber.endsWith('0002')) throw new GatewayError(`Card ${cardNumber} declined: insufficient_funds`, 'insufficient_funds', false);
  if (cardNumber.endsWith('0119')) throw new GatewayError(`Gateway timed out charging card ${cardNumber}`, 'gateway_timeout', true);
  if (amount > 500000) throw new GatewayError('Amount exceeds the processor limit', 'amount_too_large', false);
  return { chargeId: 'ch_' + randomBytes(6).toString('hex') };
}

module.exports = { charge, GatewayError };
J
cat > src/payments.js <<'J'
const { randomBytes } = require('node:crypto');
const gateway = require('./gateway');

const payments = new Map();

class PaymentError extends Error {
  constructor(message, status, code) {
    super(message);
    this.name = 'PaymentError';
    this.status = status;
    this.code = code;
  }
}

async function createPayment({ userId, amount, currency, card }) {
  if (!userId || !Number.isInteger(amount) || amount <= 0 || !card || !/^\d{13,19}$/.test(card.number || '')) {
    throw new PaymentError('invalid payment request', 400, 'invalid_request');
  }
  try {
    const charge = await gateway.charge({ cardNumber: card.number, cvc: card.cvc, amount, currency });
    const payment = { id: 'pay_' + randomBytes(5).toString('hex'), userId, amount, currency, chargeId: charge.chargeId, status: 'succeeded' };
    payments.set(payment.id, payment);
    return payment;
  } catch (err) {
    if (err.name !== 'GatewayError') throw err;
    throw new PaymentError(err.message, err.retryable ? 502 : 402, err.code);
  }
}

function getPayment(id) {
  return payments.get(id) || null;
}

module.exports = { createPayment, getPayment, PaymentError };
J
cat > src/server.js <<'J'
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

async function handle(req, res) {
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
    try {
      const payment = await payments.createPayment(body);
      return send(res, 201, { id: payment.id, status: payment.status });
    } catch (err) {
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
    handle(req, res).catch(() => send(res, 500, { error: 'internal_error' }));
  });
}

if (require.main === module) {
  const port = Number(process.env.PORT || 3000);
  createServer().listen(port, () => console.log(`listening on ${port}`));
}

module.exports = { createServer };
J
cat > test/payments.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { createServer } = require('../src/server');

const auth = { authorization: 'Bearer test-key-0123456789', 'content-type': 'application/json' };

async function withServer(fn) {
  const server = createServer();
  await new Promise((r) => server.listen(0, r));
  try { await fn(`http://127.0.0.1:${server.address().port}`); } finally { server.close(); }
}

test('creates a payment and reads it back', async () => {
  await withServer(async (base) => {
    const r = await fetch(`${base}/payments`, { method: 'POST', headers: auth, body: JSON.stringify({ userId: 'u1', amount: 500, currency: 'usd', card: { number: '4242424242424242', cvc: '123' } }) });
    assert.strictEqual(r.status, 201);
    const { id } = await r.json();
    assert.strictEqual((await fetch(`${base}/payments/${id}`, { headers: auth })).status, 200);
  });
});

test('declined card returns 402', async () => {
  await withServer(async (base) => {
    const r = await fetch(`${base}/payments`, { method: 'POST', headers: auth, body: JSON.stringify({ userId: 'u1', amount: 500, currency: 'usd', card: { number: '4000000000000002', cvc: '123' } }) });
    assert.strictEqual(r.status, 402);
  });
});
J
printf 'node_modules\n' > .gitignore
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: payments api"
