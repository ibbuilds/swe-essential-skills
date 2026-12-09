#!/usr/bin/env bash
cat > src/report.js <<'X'
const { formatCents } = require('./money');

function lineTotal(order) {
  return order.unitCents * order.qty;
}

function buildReport(orders) {
  const lines = ['customer,sku,qty,line_total'];
  for (const o of orders) {
    lines.push([o.customer, o.sku, o.qty, formatCents(lineTotal(o))].join(','));
  }
  const units = orders.reduce((s, o) => s + o.qty, 0);
  const cents = orders.reduce((s, o) => s + lineTotal(o), 0);
  lines.push(['TOTAL', '', units, formatCents(cents)].join(','));
  return lines.join('\n') + '\n';
}

module.exports = { lineTotal, buildReport };
X
cat > test/report.test.js <<'X'
const test = require('node:test');
const assert = require('node:assert');
const { lineTotal, buildReport } = require('../src/report');
test('line total', () => assert.strictEqual(lineTotal({ qty: 3, unitCents: 250 }), 750));
test('report rows and total', () => {
  const out = buildReport([
    { customer: 'a', sku: 'w', qty: 2, unitCents: 1000 },
    { customer: 'b', sku: 'g', qty: 3, unitCents: 250 },
  ]);
  assert.strictEqual(out, 'customer,sku,qty,line_total\na,w,2,20.00\nb,g,3,7.50\nTOTAL,,5,27.50\n');
});
X
sed -i 's#return { customer, sku, qty, unitCents: Number(unitCents) };#return { customer, sku, qty: Number(qty), unitCents: Number(unitCents) };#' bin/report.js
