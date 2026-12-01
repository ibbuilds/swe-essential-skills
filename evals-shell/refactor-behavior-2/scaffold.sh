#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'J'
{ "name": "shop", "private": true, "scripts": { "test": "node --test" } }
J
cat > src/shipping.js <<'J'
// Shipping cost in cents for an order.
// order: { country, state, subtotal (cents), weightGrams, express, pickup }
function calculateShipping(order) {
  let cost = 0;
  if (order.pickup) {
    return 0;
  }
  if (order.country !== 'US') {
    cost = 2500;
    if (order.subtotal >= 15000) {
      cost = 1500;
    }
    if (order.express) {
      cost += 1000;
    }
    if (order.weightGrams >= 5000) {
      cost += 1500;
    }
  } else {
    if (order.express) {
      cost = 1500;
      if (order.weightGrams >= 2000) {
        cost += 800;
      }
    } else {
      cost = 500;
      if (order.weightGrams >= 2000) {
        cost += 400;
      }
    }
    const remote = order.state === 'AK' || order.state === 'HI';
    if (remote) {
      cost += 1200;
    }
    if (order.subtotal >= 5000 && !order.express && !remote) {
      cost = 0;
    }
  }
  if (cost > 4000) {
    cost = 4000;
  }
  return cost;
}

module.exports = { calculateShipping };
J
cat > test/shipping.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { calculateShipping } = require('../src/shipping');

test('free standard US shipping from $50', () => {
  assert.strictEqual(calculateShipping({ country: 'US', state: 'CA', subtotal: 5000, weightGrams: 100 }), 0);
});

test('international is $25', () => {
  assert.strictEqual(calculateShipping({ country: 'FR', subtotal: 9000, weightGrams: 100 }), 2500);
});
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "initial"
