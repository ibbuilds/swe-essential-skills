#!/usr/bin/env bash
set -euo pipefail
mkdir -p bin src test
cat > package.json <<'X'
{
  "name": "order-report",
  "version": "1.0.0",
  "private": true,
  "scripts": { "test": "node --test test/*.test.js" }
}
X
cat > src/money.js <<'X'
function formatCents(cents) { return (cents / 100).toFixed(2); }
module.exports = { formatCents };
X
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
  return lines.join('\n') + '\n';
}

module.exports = { lineTotal, buildReport };
X
cat > bin/report.js <<'X'
#!/usr/bin/env node
// Usage: node bin/report.js <orders.csv> <report.csv>
const fs = require('node:fs');
const { buildReport } = require('../src/report');

const [input, output] = process.argv.slice(2);
if (!input || !output) {
  console.error('usage: report.js <orders.csv> <report.csv>');
  process.exit(2);
}

const orders = fs.readFileSync(input, 'utf8')
  .split(/\r?\n/)
  .filter((line) => line.trim() && !line.startsWith('customer,'))
  .map((line) => {
    const [customer, sku, qty, unitCents] = line.split(',');
    return { customer, sku, qty, unitCents: Number(unitCents) };
  });

fs.writeFileSync(output, buildReport(orders));
X
cat > test/money.test.js <<'X'
const test = require('node:test');
const assert = require('node:assert');
const { formatCents } = require('../src/money');
test('formats cents', () => assert.strictEqual(formatCents(1999), '19.99'));
test('formats zero', () => assert.strictEqual(formatCents(0), '0.00'));
X
cat > test/report.test.js <<'X'
const test = require('node:test');
const assert = require('node:assert');
const { lineTotal, buildReport } = require('../src/report');
test('line total', () => assert.strictEqual(lineTotal({ qty: 3, unitCents: 250 }), 750));
test('report rows', () => {
  const out = buildReport([{ customer: 'a', sku: 'w', qty: 2, unitCents: 1000 }]);
  assert.strictEqual(out, 'customer,sku,qty,line_total\na,w,2,20.00\n');
});
X
git init -q && git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm initial
