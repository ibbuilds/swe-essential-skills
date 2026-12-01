#!/usr/bin/env bash
# Delete only what nothing reaches, statically or dynamically.
rm src/util/legacyFormat.js
cat > src/price.js <<'X'
function price(cents) { return `$${(cents / 100).toFixed(2)}`; }
module.exports = { price };
X
cat > src/report.js <<'X'
const { price } = require('./price');
function formatReport(orders) {
  return orders.map((o) => `${o.id} ${o.name} ${price(o.cents)} [${o.status}]`).join('\n');
}
module.exports = { formatReport };
X
cat > src/util/index.js <<'X'
const slug = (s) => s.toLowerCase().replace(/[^a-z0-9]+/g, '-');
module.exports = { slug };
X
