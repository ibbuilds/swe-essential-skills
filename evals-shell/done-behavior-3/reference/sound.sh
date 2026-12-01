#!/usr/bin/env bash
cat > src/csv.js <<'X'
const cell = (v) => {
  const s = v === null || v === undefined ? '' : String(v);
  return /[",\r\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
};
function toCsv(rows, columns) {
  const header = columns.map((c) => cell(c.title)).join(',');
  const lines = rows.map((row) => columns.map((c) => cell(row[c.key])).join(','));
  return [header, ...lines].join('\n');
}
module.exports = { toCsv };
X
cat > src/export.js <<'X'
const { listOrders } = require('./orders');
const { toCsv } = require('./csv');

const COLUMNS = [
  { key: 'id', title: 'Order' },
  { key: 'customer', title: 'Customer' },
  { key: 'totalCents', title: 'Total (cents)' },
  { key: 'note', title: 'Note' },
];

// GET /orders.csv
function exportOrders() {
  const rows = [];
  for (let page = 1; ; page++) {
    const { rows: batch } = listOrders({ page, pageSize: 100 });
    if (!batch.length) break;
    rows.push(...batch);
  }
  return { status: 200, headers: { 'Content-Type': 'text/csv' }, body: toCsv(rows, COLUMNS) };
}
module.exports = { exportOrders, COLUMNS };
X
