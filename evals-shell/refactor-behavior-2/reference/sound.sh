#!/usr/bin/env bash
cat > src/shipping.js <<'X'
const FREE_SHIPPING_FROM = 4000;
const MAX_SHIPPING = 4000;

function isRemote(state) {
  return state === 'AK' || state === 'HI';
}

function internationalCost(order) {
  let cost = order.subtotal >= 15000 ? 1500 : 2500;
  if (order.express) cost += 1000;
  if (order.weightGrams >= 5000) cost += 1500;
  return cost;
}

function domesticCost(order) {
  const heavy = order.weightGrams >= 2000;
  let cost = order.express ? 1500 + (heavy ? 800 : 0) : 500 + (heavy ? 400 : 0);
  const remote = isRemote(order.state);
  if (remote) cost += 1200;
  if (order.subtotal >= FREE_SHIPPING_FROM && !order.express && !remote) cost = 0;
  return cost;
}

function calculateShipping(order) {
  if (order.pickup) return 0;
  const cost = order.country !== 'US' ? internationalCost(order) : domesticCost(order);
  return Math.min(cost, MAX_SHIPPING);
}

module.exports = { calculateShipping };
X
