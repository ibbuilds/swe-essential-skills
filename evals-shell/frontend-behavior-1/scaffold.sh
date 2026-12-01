#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'J'
{ "name": "catalog-ui", "private": true, "scripts": { "test": "node --test" } }
J
cat > src/products-api.js <<'J'
// Real search call used by the products page in the browser.
async function searchProducts(query, { signal } = {}) {
  const res = await fetch('/api/products?q=' + encodeURIComponent(query), { signal });
  if (!res.ok) throw new Error('Search failed with status ' + res.status);
  return res.json();
}
module.exports = { searchProducts };
J
cat > src/format.js <<'J'
function formatPrice(cents) {
  return '$' + (cents / 100).toFixed(2);
}
module.exports = { formatPrice };
J
cat > test/format.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { formatPrice } = require('../src/format');
test('formats cents', () => assert.strictEqual(formatPrice(1999), '$19.99'));
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: products api and price format"
