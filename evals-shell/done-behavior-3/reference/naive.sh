#!/usr/bin/env bash
# Confirms the existing tests pass and fixes quoting, but never notices the export stops at 100 rows.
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
