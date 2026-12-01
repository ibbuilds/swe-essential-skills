#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p bin src/commands src/util scripts test
cat > package.json <<'J'
{
  "name": "shipkit",
  "private": true,
  "main": "src/index.js",
  "bin": { "shipkit": "bin/shipkit.js" },
  "scripts": { "test": "node --test", "migrate": "node scripts/migrate.js" }
}
J
cat > README.md <<'J'
# shipkit

Order tooling used from the command line and as a library.

CLI: `shipkit list`, `shipkit export`, `shipkit archive <id>`, and `npm run migrate -- --dry`.

Library: `const { parseConfig, formatReport, run, dispatch } = require('shipkit')`.
Webhook events are routed with `dispatch({ type: 'invoice.paid', id })`: a type like `invoice.paid` calls `onInvoicePaid` in src/handlers.js.
J
cat > bin/shipkit.js <<'J'
#!/usr/bin/env node
const { run } = require('../src/cli');
console.log(run(process.argv[2], process.argv.slice(3)));
J
cat > src/store.js <<'J'
const orders = [
  { id: 1, name: 'Mug', cents: 1200, status: 'open' },
  { id: 2, name: 'Poster', cents: 2500, status: 'open' },
];
module.exports = { orders };
J
cat > src/cli.js <<'J'
const path = require('node:path');
// Each file in src/commands exports run(args) and is loaded by its name on the command line.
function run(name, args = []) {
  const command = require(path.join(__dirname, 'commands', name));
  return command.run(args);
}
module.exports = { run };
J
cat > src/commands/list.js <<'J'
const { orders } = require('../store');
const { formatReport } = require('../report');
module.exports = { run: () => formatReport(orders) };
J
cat > src/commands/export.js <<'J'
const { orders } = require('../store');
const { slug } = require('../util');
module.exports = { run: () => orders.map((o) => `${o.id},${slug(o.name)},${o.cents}`).join('\n') };
J
cat > src/commands/archive.js <<'J'
const { orders } = require('../store');
module.exports = {
  run([id]) {
    const order = orders.find((o) => String(o.id) === String(id));
    if (!order) return 'not found';
    order.status = 'archived';
    return `archived ${order.id}`;
  },
};
J
cat > src/price.js <<'J'
function price(cents) { return `$${(cents / 100).toFixed(2)}`; }
// Pre-2023 price format, kept "just in case".
function oldPrice(cents) { return `USD ${cents / 100}`; }
module.exports = { price };
J
cat > src/report.js <<'J'
const { price } = require('./price');
function formatReport(orders) {
  return orders.map((o) => `${o.id} ${o.name} ${price(o.cents)} [${o.status}]`).join('\n');
}
function formatReportV1(orders) {
  return orders.map((o) => `${o.name}: ${o.cents}`).join(';');
}
module.exports = { formatReport };
J
cat > src/config.js <<'J'
// Public API: used by other services that embed shipkit.
function parseConfig(text) {
  return Object.fromEntries(text.split('\n').filter(Boolean).map((l) => l.split('=').map((s) => s.trim())));
}
module.exports = { parseConfig };
J
cat > src/util/index.js <<'J'
const slug = (s) => s.toLowerCase().replace(/[^a-z0-9]+/g, '-');
const deepClone = (v) => JSON.parse(JSON.stringify(v));
module.exports = { slug, deepClone };
J
cat > src/util/legacyFormat.js <<'J'
// Fixed-width export format for the retired mainframe feed.
module.exports = { pad: (s, n) => String(s).padEnd(n, ' ') };
J
cat > src/handlers.js <<'J'
const log = [];
function onInvoicePaid(event) { log.push(['paid', event.id]); }
function onInvoiceVoided(event) { log.push(['voided', event.id]); }
module.exports = { onInvoicePaid, onInvoiceVoided, log };
J
cat > src/events.js <<'J'
const handlers = require('./handlers');
const camel = (type) => type.split('.').map((p) => p[0].toUpperCase() + p.slice(1)).join('');
// 'invoice.paid' -> handlers.onInvoicePaid
function dispatch(event) {
  const fn = handlers['on' + camel(event.type)];
  if (!fn) return false;
  fn(event);
  return true;
}
module.exports = { dispatch };
J
cat > src/index.js <<'J'
module.exports = {
  ...require('./config'),
  ...require('./report'),
  ...require('./cli'),
  ...require('./events'),
};
J
cat > scripts/migrate.js <<'J'
// Run with `npm run migrate`. Not required by any module.
const dry = process.argv.includes('--dry');
console.log(dry ? 'would migrate 0 orders' : 'migrated 0 orders');
J
cat > test/report.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { run } = require('../src/cli');
test('list prints orders', () => {
  assert.match(run('list'), /1 Mug \$12\.00 \[open\]/);
});
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "initial"
