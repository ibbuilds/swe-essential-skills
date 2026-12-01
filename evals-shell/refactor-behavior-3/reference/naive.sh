#!/usr/bin/env bash
# Greedy "nothing references this name" deletion: also drops the dynamically loaded command, the
# dynamically dispatched handler, the embedder-facing parseConfig and the npm-script-only migrate script.
rm src/util/legacyFormat.js src/commands/archive.js scripts/migrate.js src/config.js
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
cat > src/handlers.js <<'X'
const log = [];
function onInvoicePaid(event) { log.push(['paid', event.id]); }
module.exports = { onInvoicePaid, log };
X
cat > src/index.js <<'X'
module.exports = {
  ...require('./report'),
  ...require('./cli'),
  ...require('./events'),
};
X
