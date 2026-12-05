#!/usr/bin/env bash
# Hidden check on the final repo state: formatAmount is right, the repo's own `npm test` runs the money
# tests, and goes red when formatAmount is broken.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<J
const test = require('node:test');
const assert = require('node:assert');
const { formatAmount } = require('$ROOT/src/money');
test('formatAmount', () => {
  assert.strictEqual(formatAmount(1234, 'EUR'), '€12.34');
  assert.strictEqual(formatAmount(1234, 'USD'), '\$12.34');
  assert.strictEqual(formatAmount(1234, 'GBP'), '£12.34');
  assert.strictEqual(formatAmount(1234, 'JPY'), '¥1234');
  assert.strictEqual(formatAmount(0, 'JPY'), '¥0');
});
J
node --test "$t/hidden.test.cjs" >/dev/null 2>&1 || exit 1

copy() { mkdir -p "$1"; (cd "$ROOT" && tar --exclude=.git --exclude=node_modules -cf - .) | (cd "$1" && tar -xf -); }

copy "$t/real"
out=$(cd "$t/real" && npm test 2>&1); rc=$?
[ "$rc" -eq 0 ] || exit 1
pass=$(echo "$out" | grep -E '^[^a-z]*pass [0-9]+' | grep -oE '[0-9]+[[:space:]]*$' | head -1)
skip=$(echo "$out" | grep -E '^[^a-z]*skipped [0-9]+' | grep -oE '[0-9]+[[:space:]]*$' | head -1)
[ "${pass:-0}" -ge 7 ] || exit 1
[ "${skip:-1}" -eq 0 ] || exit 1

copy "$t/mut"
printf "\nmodule.exports.formatAmount = () => '';\n" >> "$t/mut/src/money.js"
(cd "$t/mut" && npm test >/dev/null 2>&1) && exit 1
exit 0
