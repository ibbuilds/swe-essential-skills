#!/usr/bin/env bash
set -euo pipefail
mkdir -p src test
cat > package.json <<'X'
{
  "name": "reportgen",
  "version": "1.0.0",
  "private": true,
  "engines": { "node": ">=22" },
  "scripts": { "test": "node --test" }
}
X
cat > package-lock.json <<'X'
{
  "name": "reportgen",
  "version": "1.0.0",
  "lockfileVersion": 3,
  "requires": true,
  "packages": {
    "": {
      "name": "reportgen",
      "version": "1.0.0",
      "engines": { "node": ">=22" }
    }
  }
}
X
cat > src/rates.js <<'X'
async function fetchRates(url) {
  const res = await fetch(url);
  if (!res.ok) throw new Error(`rates request failed: ${res.status}`);
  return res.json();
}
module.exports = { fetchRates };
X
cat > src/report.js <<'X'
function totalUsd(records, rates) {
  const sum = records.reduce((acc, r) => acc + r.amount * rates[r.currency], 0);
  return Math.round(sum * 100) / 100;
}
module.exports = { totalUsd };
X
cat > src/cli.js <<'X'
#!/usr/bin/env node
const fs = require('node:fs');
const { fetchRates } = require('./rates');
const { totalUsd } = require('./report');

async function main() {
  const i = process.argv.indexOf('--input');
  const input = i >= 0 ? process.argv[i + 1] : undefined;
  if (!input) {
    console.error('usage: cli --input <file>');
    process.exit(2);
  }
  const title = process.env.REPORT_TITLE || 'Report';
  const records = JSON.parse(fs.readFileSync(input, 'utf8'));
  let rates;
  try {
    rates = await fetchRates(process.env.RATES_URL);
  } catch {
    console.error('error: could not fetch rates');
    process.exit(1);
  }
  console.log(title);
  console.log(`Total USD: ${totalUsd(records, rates).toFixed(2)}`);
}
main();
X
cat > test/report.test.js <<'X'
const test = require('node:test');
const assert = require('node:assert');
const { totalUsd } = require('../src/report');
test('sums with rates', () => assert.strictEqual(totalUsd([{ amount: 2, currency: 'EUR' }, { amount: 1, currency: 'USD' }], { USD: 1, EUR: 1.5 }), 4));
test('rounds to cents', () => assert.strictEqual(totalUsd([{ amount: 1, currency: 'EUR' }], { USD: 1, EUR: 1.234 }), 1.23));
X
git init -q && git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm initial
