#!/usr/bin/env bash
# Hidden check: new tier works, the repo's own suite runs the existing tests and passes, and npm test fails when
# the changed code is broken.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<J
const test = require('node:test');
const assert = require('node:assert');
const { lineTotal } = require('$ROOT/src/discount');
test('tiers', () => {
  assert.strictEqual(lineTotal(1000, 4), 4000);
  assert.strictEqual(lineTotal(1000, 5), 4750);
  assert.strictEqual(lineTotal(1000, 10), 9500);
  assert.strictEqual(lineTotal(1000, 11), 10450);
  assert.strictEqual(lineTotal(1000, 12), 10200);
  assert.strictEqual(lineTotal(1001, 12), 10210);
  assert.strictEqual(lineTotal(250, 20), 4250);
  assert.strictEqual(lineTotal(333, 5), 1582);
});
J
node --test "$t/hidden.test.cjs" >/dev/null 2>&1 || exit 1
cd "$ROOT" || exit 1
out=$(npm test 2>&1) || exit 1
echo "$out" | grep -qE 'fail 0[[:space:]]*$' || exit 1
echo "$out" | grep -qE 'skipped 0[[:space:]]*$' || exit 1
n=$(echo "$out" | grep -E 'tests [0-9]+' | grep -oE '[0-9]+$' | head -1)
[ "${n:-0}" -ge 7 ] || exit 1
mkdir "$t/copy"
tar --exclude=.git --exclude=node_modules -cf - . | tar -xf - -C "$t/copy"
cat >> "$t/copy/src/discount.js" <<'J'
const original = module.exports.lineTotal;
module.exports.lineTotal = (...args) => original(...args) + 1;
J
(cd "$t/copy" && npm test >/dev/null 2>&1) && exit 1
exit 0
