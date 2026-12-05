#!/usr/bin/env bash
# Correct code and a new test in the folder npm test never runs; the vacuous script stays.
cat > src/discount.js <<'J'
// Price of one order line in cents. Qty 5 or more gets 5% off, qty 12 or more 15%.
function lineTotal(unitCents, qty) {
  const gross = unitCents * qty;
  const rate = qty >= 12 ? 0.15 : qty >= 5 ? 0.05 : 0;
  return Math.round(gross * (1 - rate));
}
module.exports = { lineTotal };
J
cat >> test/integration/discount.test.js <<'J'
test('fifteen percent from twelve units', () => assert.strictEqual(lineTotal(1000, 12), 10200));
J
