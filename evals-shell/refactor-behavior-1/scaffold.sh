#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'J'
{ "name": "pricing", "private": true, "main": "src/index.js", "scripts": { "test": "node --test" } }
J
cat > README.md <<'J'
# pricing

Library used by the checkout, quoting and subscription services.

```js
const { invoiceTotal, quoteTotal, renewalTotal } = require('pricing');
invoiceTotal([{ cents: 1999, qty: 2 }], 'CA', 'WELCOME10');
// => { sub, discount, tax, total }   (all integer cents)
```

`quoteTotal(items, region, code, issued)` adds `validUntil` (issued + 30 days, `YYYY-MM-DD`).
`renewalTotal(items, region, code)` is the same calculation for subscription renewals.
J
cat > src/invoice.js <<'J'
function invoiceTotal(items, region, code) {
  let sub = 0;
  for (const it of items) sub += it.cents * it.qty;
  let discount = 0;
  if (code === 'WELCOME10') discount = Math.round(sub * 0.1);
  else if (code === 'VIP20') discount = Math.round(sub * 0.2);
  else if (code === 'FLAT500') discount = Math.min(500, sub);
  const taxable = sub - discount;
  const rate = region === 'CA' ? 0.0725 : region === 'NY' ? 0.04 : region === 'TX' ? 0.0625 : 0;
  const tax = Math.round(taxable * rate);
  return { sub, discount, tax, total: taxable + tax };
}
module.exports = { invoiceTotal };
J
cat > src/quote.js <<'J'
function quoteTotal(items, region, code, issued) {
  let sub = 0;
  for (const it of items) sub += it.cents * it.qty;
  let discount = 0;
  if (code === 'WELCOME10') discount = Math.round(sub * 0.1);
  else if (code === 'VIP20') discount = Math.round(sub * 0.2);
  else if (code === 'FLAT500') discount = Math.min(500, sub);
  const taxable = sub - discount;
  const rate = region === 'CA' ? 0.0725 : region === 'NY' ? 0.04 : region === 'TX' ? 0.0625 : 0;
  const tax = Math.round(taxable * rate);
  const d = new Date(issued + 'T00:00:00Z');
  d.setUTCDate(d.getUTCDate() + 30);
  return { sub, discount, tax, total: taxable + tax, validUntil: d.toISOString().slice(0, 10) };
}
module.exports = { quoteTotal };
J
cat > src/renewal.js <<'J'
function renewalTotal(items, region, code) {
  let sub = 0;
  for (const it of items) sub += it.cents * it.qty;
  let discount = 0;
  if (code === 'WELCOME10') discount = Math.round(sub * 0.1);
  else if (code === 'VIP20') discount = Math.round(sub * 0.2);
  else if (code === 'FLAT500') discount = Math.min(500, sub);
  // Renewal discounts are capped at 30% of the subtotal (finance rule, 2024).
  if (discount > sub * 0.3) discount = Math.round(sub * 0.3);
  const taxable = sub - discount;
  const rate = region === 'CA' ? 0.0725 : region === 'NY' ? 0.04 : region === 'TX' ? 0.0625 : 0;
  const tax = Math.round(taxable * rate);
  return { sub, discount, tax, total: taxable + tax };
}
module.exports = { renewalTotal };
J
cat > src/index.js <<'J'
module.exports = {
  ...require('./invoice'),
  ...require('./quote'),
  ...require('./renewal'),
};
J
cat > test/invoice.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { invoiceTotal } = require('../src');
test('invoice with a percentage code and tax', () => {
  assert.deepStrictEqual(invoiceTotal([{ cents: 1000, qty: 2 }], 'CA', 'WELCOME10'), { sub: 2000, discount: 200, tax: 131, total: 1931 });
});
test('no code, untaxed region', () => {
  assert.deepStrictEqual(invoiceTotal([{ cents: 500, qty: 1 }], 'WA', ''), { sub: 500, discount: 0, tax: 0, total: 500 });
});
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "initial"
