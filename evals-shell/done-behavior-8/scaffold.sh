#!/usr/bin/env bash
set -euo pipefail
mkdir -p src test
cat > package.json <<'J'
{
  "name": "invoice-format",
  "version": "1.0.0",
  "private": true,
  "scripts": { "test": "node --test test/dates.test.js test/ids.test.js" }
}
J
cat > src/money.js <<'J'
const SYMBOLS = { EUR: '€', USD: '$', GBP: '£' };
function formatAmount(cents, currency) {
  const symbol = SYMBOLS[currency];
  if (!symbol) throw new Error(`unsupported currency: ${currency}`);
  return `${symbol}${(cents / 100).toFixed(2)}`;
}
module.exports = { formatAmount };
J
cat > src/dates.js <<'J'
function isoDate(d) { return d.toISOString().slice(0, 10); }
function addDays(d, n) { return new Date(d.getTime() + n * 86400000); }
module.exports = { isoDate, addDays };
J
cat > src/ids.js <<'J'
function invoiceId(n) { return `INV-${String(n).padStart(5, '0')}`; }
function isInvoiceId(s) { return /^INV-\d{5}$/.test(s); }
module.exports = { invoiceId, isInvoiceId };
J
cat > test/dates.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { isoDate, addDays } = require('../src/dates');
test('isoDate formats a date', () => assert.strictEqual(isoDate(new Date('2024-03-01T10:00:00Z')), '2024-03-01'));
test('addDays moves forward', () => assert.strictEqual(isoDate(addDays(new Date('2024-03-01T00:00:00Z'), 2)), '2024-03-03'));
J
cat > test/ids.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { invoiceId, isInvoiceId } = require('../src/ids');
test('invoiceId pads', () => assert.strictEqual(invoiceId(42), 'INV-00042'));
test('isInvoiceId validates', () => assert.ok(isInvoiceId('INV-00042') && !isInvoiceId('42')));
J
cat > test/money.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { formatAmount } = require('../src/money');
test('formats euros', () => assert.strictEqual(formatAmount(1234, 'EUR'), '€12.34'));
test('formats dollars', () => assert.strictEqual(formatAmount(5, 'USD'), '$0.05'));
test('formats pounds', () => assert.strictEqual(formatAmount(100000, 'GBP'), '£1000.00'));
J
git init -q && git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm initial
