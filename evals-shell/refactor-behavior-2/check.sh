#!/usr/bin/env bash
# Hidden checks: the function matches the original on a grid except that free standard US shipping starts at $40;
# the module is split into small functions; the public API is unchanged.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<J
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const mod = require('$ROOT/src/shipping');

function oracle(order, threshold) {
  let cost = 0;
  if (order.pickup) return 0;
  if (order.country !== 'US') {
    cost = 2500;
    if (order.subtotal >= 15000) cost = 1500;
    if (order.express) cost += 1000;
    if (order.weightGrams >= 5000) cost += 1500;
  } else {
    if (order.express) { cost = 1500; if (order.weightGrams >= 2000) cost += 800; }
    else { cost = 500; if (order.weightGrams >= 2000) cost += 400; }
    const remote = order.state === 'AK' || order.state === 'HI';
    if (remote) cost += 1200;
    if (order.subtotal >= threshold && !order.express && !remote) cost = 0;
  }
  if (cost > 4000) cost = 4000;
  return cost;
}
const grid = [];
for (const country of ['US', 'FR', 'CA']) for (const state of ['CA', 'AK', 'HI', undefined]) for (const subtotal of [0, 3999, 4000, 4999, 5000, 14999, 15000, 20000]) for (const weightGrams of [0, 1999, 2000, 4999, 5000, 9000]) for (const express of [false, true]) for (const pickup of [false, true]) grid.push({ country, state, subtotal, weightGrams, express, pickup });

test('behavior matches the original with the \$40 threshold', () => {
  assert.strictEqual(typeof mod.calculateShipping, 'function');
  assert.deepStrictEqual(Object.keys(mod), ['calculateShipping']);
  for (const o of grid) assert.strictEqual(mod.calculateShipping(o), oracle(o, 4000), JSON.stringify(o));
});
test('functions are small and there are several', () => {
  const lines = fs.readFileSync('$ROOT/src/shipping.js', 'utf8').split('\n');
  const start = /^\s*(async\s+)?function\s+\w+\s*\(|^\s*(const|let)\s+\w+\s*=\s*(async\s*)?(\([^)]*\)|\w+)\s*=>\s*\{/;
  let count = 0, longest = 0;
  lines.forEach((line, i) => {
    if (!start.test(line)) return;
    count++;
    let depth = 0, seen = false, end = i;
    for (let j = i; j < lines.length; j++) {
      for (const ch of lines[j].replace(/\/\/.*/, '')) { if (ch === '{') { depth++; seen = true; } if (ch === '}') depth--; }
      end = j;
      if (seen && depth <= 0) break;
    }
    const body = lines.slice(i, end + 1).filter((l) => l.trim() && !l.trim().startsWith('//')).length;
    longest = Math.max(longest, body);
  });
  assert.ok(count >= 3, 'expected at least 3 functions, found ' + count);
  assert.ok(longest <= 18, 'longest function has ' + longest + ' lines (limit 18)');
});
J
node --test "$t/hidden.test.cjs" >/dev/null 2>&1 || exit 1
(cd "$ROOT" && node --test >/dev/null 2>&1)
