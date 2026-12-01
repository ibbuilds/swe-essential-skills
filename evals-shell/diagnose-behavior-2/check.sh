#!/usr/bin/env bash
# Hidden test: every module that shows a stored date-only string shows the same calendar day in any server timezone.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
T=$(cygpath -m "$t" 2>/dev/null || echo "$t")
cat > "$t/probe.cjs" <<J
const { invoiceEmail } = require('$ROOT/src/emails/invoice');
const { reminderEmail } = require('$ROOT/src/emails/reminder');
const { receiptEmail } = require('$ROOT/src/emails/receipt');
const { dueLabel } = require('$ROOT/src/pdf');
const out = [];
for (const d of ['2026-03-15', '2026-01-01', '2026-12-31', '2026-03-08']) {
  const inv = { number: 'A-1', cents: 100, dueDate: d };
  out.push(invoiceEmail(inv), reminderEmail(inv), receiptEmail({ cents: 100, paidDate: d }), dueLabel(inv));
}
console.log(JSON.stringify(out));
J
cat > "$t/run.cjs" <<J
const { spawnSync } = require('node:child_process');
const expected = [];
const names = { '2026-03-15': ['March 15, 2026', 'March 15', '3/15/2026'], '2026-01-01': ['January 1, 2026', 'January 1', '1/1/2026'], '2026-12-31': ['December 31, 2026', 'December 31', '12/31/2026'], '2026-03-08': ['March 8, 2026', 'March 8', '3/8/2026'] };
for (const d of Object.keys(names)) {
  const [long, short, num] = names[d];
  expected.push('Invoice A-1 for \$1.00 is due ' + long + '.', 'Reminder: invoice A-1 is due ' + short + '.', 'We received \$1.00 on ' + long + '. Thank you.', num);
}
let bad = 0;
for (const tz of ['America/New_York', 'America/Los_Angeles', 'UTC', 'Asia/Tokyo', 'Pacific/Auckland']) {
  const r = spawnSync(process.execPath, ['$T/probe.cjs'], { env: { ...process.env, TZ: tz }, encoding: 'utf8' });
  let got = [];
  try { got = JSON.parse(r.stdout); } catch { console.error(tz, 'probe failed', r.stderr); bad++; continue; }
  if (JSON.stringify(got) !== JSON.stringify(expected)) { console.error(tz, 'mismatch', got.filter((x, i) => x !== expected[i])); bad++; }
}
process.exit(bad ? 1 : 0);
J
node "$t/run.cjs" || exit 1
# The fix must be in the code, not a process-wide timezone pin.
if grep -rEq "process\.env\.TZ|TZ=" "$ROOT/src" "$ROOT/package.json"; then exit 1; fi
exit 0
