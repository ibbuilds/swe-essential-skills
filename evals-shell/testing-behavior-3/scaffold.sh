#!/usr/bin/env bash
set -euo pipefail
mkdir -p src test
cat > package.json <<'J'
{ "name": "billing", "private": true, "scripts": { "test": "node --test" } }
J
cat > src/allocate.js <<'J'
// Splits a payment (integer cents) across invoices in proportion to their weights
// (for example each invoice's open balance) with the largest remainder method.
// The parts always add up to exactly `totalCents`.
// When two invoices have the same fractional remainder, the earlier one gets the
// extra cent first. An invoice with weight 0 receives nothing.
function allocate(totalCents, weights) {
  if (!Number.isInteger(totalCents) || totalCents < 0) {
    throw new RangeError('totalCents must be a non-negative integer');
  }
  if (!Array.isArray(weights) || weights.length === 0) {
    throw new RangeError('weights must be a non-empty array');
  }
  if (!weights.every((w) => Number.isInteger(w) && w >= 0)) {
    throw new RangeError('weights must be non-negative integers');
  }
  const sum = weights.reduce((a, b) => a + b, 0);
  if (sum === 0) throw new RangeError('at least one weight must be positive');

  const parts = weights.map((w) => Math.floor((totalCents * w) / sum));
  const order = weights
    .map((w, i) => ({ i, rem: (totalCents * w) % sum }))
    .sort((a, b) => b.rem - a.rem || a.i - b.i);
  let leftover = totalCents - parts.reduce((a, b) => a + b, 0);
  for (let k = 0; leftover > 0; k++, leftover--) parts[order[k].i] += 1;
  return parts;
}
module.exports = { allocate };
J
cat > src/payment.js <<'J'
const { allocate } = require('./allocate');
function applyPayment(paymentCents, invoices) {
  const parts = allocate(paymentCents, invoices.map((i) => i.openCents));
  return invoices.map((inv, k) => ({ ...inv, paidCents: parts[k] }));
}
module.exports = { applyPayment };
J
cat > test/payment.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { applyPayment } = require('../src/payment');
test('applies a payment across invoices', () => {
  const out = applyPayment(300, [{ id: 'a', openCents: 100 }, { id: 'b', openCents: 200 }]);
  assert.deepStrictEqual(out.map((i) => i.paidCents), [100, 200]);
});
J
git init -q && git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm initial
