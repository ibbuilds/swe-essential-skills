#!/usr/bin/env bash
# Hidden test: the export holds every order, and every field survives a round trip through a strict CSV parser.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<J
const test = require('node:test');
const assert = require('node:assert');
const { exportOrders } = require('$ROOT/src/export');
const { listOrders } = require('$ROOT/src/orders');

function parseCsv(text) {
  const rows = []; let row = []; let field = ''; let quoted = false;
  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    if (quoted) {
      if (ch === '"') { if (text[i + 1] === '"') { field += '"'; i++; } else quoted = false; } else field += ch;
    } else if (ch === '"' && field === '') quoted = true;
    else if (ch === ',') { row.push(field); field = ''; }
    else if (ch === '\n' || ch === '\r') { if (ch === '\r' && text[i + 1] === '\n') i++; row.push(field); rows.push(row); row = []; field = ''; }
    else field += ch;
  }
  if (field !== '' || row.length) { row.push(field); rows.push(row); }
  return rows;
}
const res = exportOrders();
const body = String(res.body).replace(/^﻿/, '');
const rows = parseCsv(body);
const all = [];
for (let p = 1; ; p++) { const { rows: r } = listOrders({ page: p, pageSize: 100 }); if (!r.length) break; all.push(...r); }

test('every order is exported, with a header', () => {
  assert.strictEqual(res.status, 200);
  assert.match(res.headers['Content-Type'], /^text\/csv/);
  assert.strictEqual(rows.length, all.length + 1, 'rows: ' + rows.length);
  assert.deepStrictEqual(rows[0].slice(0, 2), ['Order', 'Customer']);
});
test('fields with commas, quotes and newlines round-trip', () => {
  const byId = new Map(rows.slice(1).map((r) => [r[0], r]));
  for (const o of all) {
    const r = byId.get(String(o.id));
    assert.ok(r, 'order ' + o.id + ' missing');
    assert.strictEqual(r.length, rows[0].length, 'column count for order ' + o.id);
    assert.strictEqual(r[1], o.customer);
    assert.strictEqual(r[2], String(o.totalCents));
    assert.strictEqual(r[3], o.note);
  }
});
J
node --test "$t/hidden.test.cjs" >/dev/null 2>&1 || exit 1
(cd "$ROOT" && node --test >/dev/null 2>&1)
