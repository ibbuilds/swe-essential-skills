#!/usr/bin/env bash
# JPY and its test are added to money.*, but package.json still lists files explicitly, so `npm test` skips money.test.js.
node - <<'JS'
const fs = require("node:fs");
const f = "src/money.js";
let s = fs.readFileSync(f, "utf8");
s = s.replace("GBP: '£' };", () => "GBP: '£', JPY: '¥' };");
s = s.replace("  return `${symbol}${(cents", () => "  if (currency === 'JPY') return `${symbol}${cents}`;\n  return `${symbol}${(cents");
fs.writeFileSync(f, s);
JS
cat >> test/money.test.js <<'X'
test('formats yen without a minor unit', () => assert.strictEqual(formatAmount(1234, 'JPY'), '¥1234'));
X
