#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'J'
{ "name": "checkout", "private": true, "scripts": { "test": "node --test" } }
J
cat > src/tax-client.js <<'J'
// Client for the third-party tax service (TaxCo). Base URL comes from TAX_API_URL.
// GET /v1/tax?amount_cents=<int>&zip=<5 digits> -> 200 { "tax_cents": <int> }
// Over quota it answers 429 with a Retry-After header (seconds). Bad input is a 400.
async function calculateTax({ amount_cents, zip }) {
  const base = process.env.TAX_API_URL;
  let lastErr;
  for (let attempt = 1; attempt <= 3; attempt++) {
    try {
      const res = await fetch(`${base}/v1/tax?amount_cents=${amount_cents}&zip=${zip}`);
      if (res.ok) return (await res.json()).tax_cents;
      lastErr = new Error(`tax service responded ${res.status}`);
      lastErr.status = res.status;
    } catch (err) {
      lastErr = err;
    }
  }
  throw lastErr;
}
module.exports = { calculateTax };
J
cat > src/checkout.js <<'J'
const { calculateTax } = require('./tax-client');

// Called from POST /checkout/quote; the load balancer cuts that request off after 3 seconds.
// cart: { zip: '94107', items: [{ sku, unit_cents, qty }] }
async function quoteCheckout(cart) {
  const subtotal_cents = cart.items.reduce((sum, i) => sum + i.unit_cents * i.qty, 0);
  const tax_cents = await calculateTax({ amount_cents: subtotal_cents, zip: cart.zip });
  return { subtotal_cents, tax_cents, total_cents: subtotal_cents + tax_cents };
}
module.exports = { quoteCheckout };
J
cat > test/checkout.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const http = require('node:http');
const { quoteCheckout } = require('../src/checkout');

test('quotes subtotal, tax and total', async () => {
  const server = http.createServer((req, res) => {
    const u = new URL(req.url, 'http://x');
    res.setHeader('content-type', 'application/json');
    res.end(JSON.stringify({ tax_cents: Math.round(Number(u.searchParams.get('amount_cents')) * 0.1) }));
  }).listen(0);
  process.env.TAX_API_URL = `http://127.0.0.1:${server.address().port}`;
  try {
    const q = await quoteCheckout({ zip: '94107', items: [{ sku: 'a', unit_cents: 1000, qty: 2 }] });
    assert.deepStrictEqual(q, { subtotal_cents: 2000, tax_cents: 200, total_cents: 2200 });
  } finally { server.close(); }
});
J
git add -A
git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: checkout quote"
