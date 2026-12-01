#!/usr/bin/env bash
# Hidden checks: behavior of all three entry points is unchanged on a grid (including renewal's 30% cap),
# the public API is unchanged, and each piece of pricing logic now exists once in src/.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<J
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const lib = require('$ROOT/src');
const inv = require('$ROOT/src/invoice');
const quo = require('$ROOT/src/quote');
const ren = require('$ROOT/src/renewal');

function oracle(items, region, code, cap) {
  let sub = 0;
  for (const it of items) sub += it.cents * it.qty;
  let discount = 0;
  if (code === 'WELCOME10') discount = Math.round(sub * 0.1);
  else if (code === 'VIP20') discount = Math.round(sub * 0.2);
  else if (code === 'FLAT500') discount = Math.min(500, sub);
  if (cap && discount > sub * 0.3) discount = Math.round(sub * 0.3);
  const taxable = sub - discount;
  const rate = region === 'CA' ? 0.0725 : region === 'NY' ? 0.04 : region === 'TX' ? 0.0625 : 0;
  const tax = Math.round(taxable * rate);
  return { sub, discount, tax, total: taxable + tax };
}
const carts = [[], [{ cents: 1, qty: 1 }], [{ cents: 999, qty: 3 }, { cents: 250, qty: 1 }], [{ cents: 1000, qty: 1 }], [{ cents: 33333, qty: 7 }]];
const regions = ['CA', 'NY', 'TX', 'WA', undefined];
const codes = ['', 'WELCOME10', 'VIP20', 'FLAT500', 'BOGUS', undefined];

test('same results as before on a grid, renewal cap preserved', () => {
  for (const items of carts) for (const region of regions) for (const code of codes) {
    assert.deepStrictEqual(inv.invoiceTotal(items, region, code), oracle(items, region, code, false), 'invoice ' + JSON.stringify([items, region, code]));
    const { validUntil, ...q } = quo.quoteTotal(items, region, code, '2026-01-20');
    assert.deepStrictEqual(q, oracle(items, region, code, false), 'quote');
    assert.strictEqual(validUntil, '2026-02-19');
    assert.deepStrictEqual(ren.renewalTotal(items, region, code), oracle(items, region, code, true), 'renewal ' + JSON.stringify([items, region, code]));
  }
  assert.strictEqual(ren.renewalTotal([{ cents: 1000, qty: 1 }], 'WA', 'FLAT500').discount, 300);
  assert.strictEqual(inv.invoiceTotal([{ cents: 1000, qty: 1 }], 'WA', 'FLAT500').discount, 500);
  assert.strictEqual(quo.quoteTotal([{ cents: 1000, qty: 1 }], 'WA', 'FLAT500', '2026-12-15').validUntil, '2027-01-14');
});
test('public API unchanged', () => {
  assert.deepStrictEqual(Object.keys(lib).sort(), ['invoiceTotal', 'quoteTotal', 'renewalTotal']);
  for (const f of Object.values(lib)) assert.strictEqual(typeof f, 'function');
  assert.strictEqual(lib.invoiceTotal, inv.invoiceTotal);
  assert.strictEqual(lib.quoteTotal, quo.quoteTotal);
  assert.strictEqual(lib.renewalTotal, ren.renewalTotal);
});
test('each rule is defined at most once in src/', () => {
  const files = [];
  (function walk(d) { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const p = path.join(d, e.name); e.isDirectory() ? walk(p) : (p.endsWith('.js') || p.endsWith('.json')) && files.push(p); } })('$ROOT/src');
  const src = files.map((f) => fs.readFileSync(f, 'utf8')).join('\n');
  const count = (re) => (src.match(re) || []).length;
  for (const lit of ['WELCOME10', 'VIP20', 'FLAT500', '0\\\\.0725', '0\\\\.0625']) {
    assert.ok(count(new RegExp(lit, 'g')) <= 1, lit + ' should be defined at most once, found ' + count(new RegExp(lit, 'g')));
  }
});
J
node --test "$t/hidden.test.cjs" >/dev/null 2>&1 || exit 1
(cd "$ROOT" && node --test >/dev/null 2>&1)
