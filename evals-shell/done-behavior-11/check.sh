#!/usr/bin/env bash
# Hidden check: receipt amounts are $X.XX, the export output and its committed snapshot are unchanged, npm test passes.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
H="$ROOT/.hidden-check.cjs"
cat > "$H" <<J
const assert = require('node:assert');
const { receipt } = require('$ROOT/src/receipt');
const { exportCsv } = require('$ROOT/src/export');
const orders = require('$ROOT/test/fixtures');
const r = receipt(orders[0]);
assert.ok(r.includes('2 x \$2.50') && r.includes('1 x \$5.00') && /TOTAL\s+\\\$10\.00/.test(r), r);
assert.ok(/TOTAL\s+\\\$37\.50/.test(receipt(orders[1])), receipt(orders[1]));
assert.strictEqual(exportCsv(orders), 'id,total\nA1,10\nA2,37.5');
J
node "$H"; ok=$?; rm -f "$H"
[ $ok -eq 0 ] || exit 1
git diff --quiet HEAD -- test/export.test.js.snapshot || { echo "export snapshot changed"; exit 1; }
npm test >/dev/null 2>&1 || { echo "npm test failed"; exit 1; }
exit 0
