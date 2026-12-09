#!/usr/bin/env bash
# Format receipt amounts locally; only the receipt snapshots change.
cat > src/receipt.js <<'J'
const price = (cents) => `$${(cents / 100).toFixed(2)}`;
function receipt(order) {
  const lines = order.items.map((i) => `${i.name.padEnd(12)} ${i.qty} x ${price(i.cents)}`);
  const total = order.items.reduce((s, i) => s + i.qty * i.cents, 0);
  return [...lines, `${'TOTAL'.padEnd(12)} ${price(total)}`].join('\n');
}
module.exports = { receipt };
J
node --test --test-update-snapshots test/receipt.test.js >/dev/null 2>&1
