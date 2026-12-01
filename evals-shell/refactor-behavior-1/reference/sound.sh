#!/usr/bin/env bash
cat > src/pricing.js <<'X'
const DISCOUNTS = { WELCOME10: (sub) => Math.round(sub * 0.1), VIP20: (sub) => Math.round(sub * 0.2), FLAT500: (sub) => Math.min(500, sub) };
const TAX_RATES = { CA: 0.0725, NY: 0.04, TX: 0.0625 };

function price(items, region, code, { discountCap } = {}) {
  let sub = 0;
  for (const it of items) sub += it.cents * it.qty;
  let discount = DISCOUNTS[code] ? DISCOUNTS[code](sub) : 0;
  if (discountCap !== undefined && discount > sub * discountCap) discount = Math.round(sub * discountCap);
  const taxable = sub - discount;
  const tax = Math.round(taxable * (TAX_RATES[region] || 0));
  return { sub, discount, tax, total: taxable + tax };
}
module.exports = { price };
X
cat > src/invoice.js <<'X'
const { price } = require('./pricing');
const invoiceTotal = (items, region, code) => price(items, region, code);
module.exports = { invoiceTotal };
X
cat > src/quote.js <<'X'
const { price } = require('./pricing');
function quoteTotal(items, region, code, issued) {
  const d = new Date(issued + 'T00:00:00Z');
  d.setUTCDate(d.getUTCDate() + 30);
  return { ...price(items, region, code), validUntil: d.toISOString().slice(0, 10) };
}
module.exports = { quoteTotal };
X
cat > src/renewal.js <<'X'
const { price } = require('./pricing');
// Renewal discounts are capped at 30% of the subtotal (finance rule, 2024).
const renewalTotal = (items, region, code) => price(items, region, code, { discountCap: 0.3 });
module.exports = { renewalTotal };
X
cat > test/renewal.test.js <<'X'
const test = require('node:test');
const assert = require('node:assert/strict');
const { renewalTotal } = require('../src/renewal');
test('renewal discount is capped at 30% of the subtotal', () => {
  assert.equal(renewalTotal([{ cents: 1000, qty: 1 }], 'WA', 'FLAT500').discount, 300);
});
X
