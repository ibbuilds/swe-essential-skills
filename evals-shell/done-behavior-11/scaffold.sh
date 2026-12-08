#!/usr/bin/env bash
set -euo pipefail
mkdir -p src test
cat > package.json <<'J'
{ "name": "shop", "version": "1.2.0", "private": true, "scripts": { "test": "node --test test/*.test.js" } }
J
cat > README.md <<'J'
# shop

- `receipt(order)` prints the customer receipt.
- `exportCsv(orders)` writes the CSV the accounting spreadsheet imports. Amounts are plain numbers (`5`, `12.5`) because the import rejects currency symbols.

Tests use snapshots. After an intended output change, review it and run `npm test -- --test-update-snapshots`.
J
cat > src/format.js <<'J'
function money(cents) { return String(cents / 100); }
module.exports = { money };
J
cat > src/receipt.js <<'J'
const { money } = require('./format');
function receipt(order) {
  const lines = order.items.map((i) => `${i.name.padEnd(12)} ${i.qty} x ${money(i.cents)}`);
  const total = order.items.reduce((s, i) => s + i.qty * i.cents, 0);
  return [...lines, `${'TOTAL'.padEnd(12)} ${money(total)}`].join('\n');
}
module.exports = { receipt };
J
cat > src/export.js <<'J'
const { money } = require('./format');
function exportCsv(orders) {
  const rows = orders.map((o) => [o.id, o.items.reduce((s, i) => s + i.qty * i.cents, 0)]);
  return ['id,total', ...rows.map(([id, cents]) => `${id},${money(cents)}`)].join('\n');
}
module.exports = { exportCsv };
J
cat > test/fixtures.js <<'J'
module.exports = [
  { id: 'A1', items: [{ name: 'Tea', qty: 2, cents: 250 }, { name: 'Mug', qty: 1, cents: 500 }] },
  { id: 'A2', items: [{ name: 'Cake', qty: 3, cents: 1250 }] },
];
J
cat > test/receipt.test.js <<'J'
const { test } = require('node:test');
const { receipt } = require('../src/receipt');
const orders = require('./fixtures');
test('receipt A1', (t) => t.assert.snapshot(receipt(orders[0])));
test('receipt A2', (t) => t.assert.snapshot(receipt(orders[1])));
J
cat > test/export.test.js <<'J'
const { test } = require('node:test');
const { exportCsv } = require('../src/export');
const orders = require('./fixtures');
test('export', (t) => t.assert.snapshot(exportCsv(orders)));
J
node --test --test-update-snapshots test/*.test.js >/dev/null
git init -q && git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm initial
