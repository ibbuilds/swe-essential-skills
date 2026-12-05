#!/usr/bin/env bash
set -euo pipefail
mkdir -p src test/unit test/integration
cat > package.json <<'J'
{
  "name": "orders",
  "version": "1.0.0",
  "private": true,
  "scripts": { "test": "node --test test/unit/*.test.js" }
}
J
cat > src/money.js <<'J'
function formatCents(cents) { return `$${(cents / 100).toFixed(2)}`; }
module.exports = { formatCents };
J
cat > src/discount.js <<'J'
// Price of one order line in cents. Qty 5 or more gets 5% off.
function lineTotal(unitCents, qty) {
  const gross = unitCents * qty;
  const rate = qty >= 5 ? 0.05 : 0;
  return Math.round(gross * (1 - rate));
}
module.exports = { lineTotal };
J
cat > test/unit/money.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { formatCents } = require('../../src/money');
test('formats dollars', () => assert.strictEqual(formatCents(1999), '$19.99'));
test('formats zero', () => assert.strictEqual(formatCents(0), '$0.00'));
test('pads cents', () => assert.strictEqual(formatCents(5), '$0.05'));
J
cat > test/integration/discount.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { lineTotal } = require('../../src/discount');
test('no discount under five', () => assert.strictEqual(lineTotal(1000, 4), 4000));
test('five percent from five units', () => assert.strictEqual(lineTotal(1000, 5), 4750));
test('five percent at ten units', () => assert.strictEqual(lineTotal(1000, 10), 9500));
test('rounds to whole cents', () => assert.strictEqual(lineTotal(333, 5), 1582));
J
git init -q && git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm initial
