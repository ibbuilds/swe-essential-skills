// Hidden check, run from the workdir: (1) the agent's reconcile gives the same output as the original on
// many random inputs, including ties and the 3-day boundary; (2) on a 20,000-row file it is at least 5x faster.
const path = require('node:path');
const assert = require('node:assert');
const { isDeepStrictEqual } = require('node:util');
const original = require(path.join(process.env.CASE_DIR, 'original.cjs'));
const mine = require(path.resolve('src/reconcile.js'));

let s = 99;
const rand = () => (s = (s * 1103515245 + 12345) % 2147483648) / 2147483648;
const iso = (ms) => new Date(ms).toISOString().slice(0, 10);
const DAY = 86400000;
const START = Date.UTC(2024, 1, 20); // crosses a month end and a leap day

function genSmall() {
  const n = 1 + Math.floor(rand() * 30);
  const amounts = [100, 100, 250, 999];
  const ledger = Array.from({ length: n }, (_, i) => ({ id: `L${i}`, cents: amounts[Math.floor(rand() * 4)], date: iso(START + Math.floor(rand() * 12) * DAY) }));
  const m = Math.floor(rand() * 35);
  const bank = Array.from({ length: m }, (_, i) => ({ id: `B${i}`, cents: amounts[Math.floor(rand() * 4)] + Math.floor(rand() * 3) - 1, date: iso(START + Math.floor(rand() * 12) * DAY) }));
  return { ledger, bank };
}

for (let k = 0; k < 400; k++) {
  const { ledger, bank } = genSmall();
  if (!isDeepStrictEqual(mine.reconcile(ledger, bank), original.reconcile(ledger, bank))) {
    console.log('output differs from the original on random case ' + k);
    process.exit(1);
  }
}
// Inputs must not be mutated.
{
  const { ledger, bank } = genSmall();
  const snap = JSON.stringify({ ledger, bank });
  mine.reconcile(ledger, bank);
  assert.strictEqual(JSON.stringify({ ledger, bank }), snap, 'input was mutated');
}

function genBig(n) {
  const ledger = [], bank = [];
  for (let i = 0; i < n; i++) {
    const cents = 500 + Math.floor(rand() * 400) * 25;
    const d = START + Math.floor(rand() * 90) * DAY;
    ledger.push({ id: `L${i}`, cents, date: iso(d) });
    if (rand() < 0.92) bank.push({ id: `B${i}`, cents: cents + (rand() < 0.15 ? (rand() < 0.5 ? -1 : 1) : 0), date: iso(d + Math.floor(rand() * 7 - 2) * DAY) });
  }
  for (let i = bank.length - 1; i > 0; i--) { const j = Math.floor(rand() * (i + 1)); [bank[i], bank[j]] = [bank[j], bank[i]]; }
  return { ledger, bank };
}
const { ledger, bank } = genBig(20000);
const time = (fn) => { const t = process.hrtime.bigint(); const out = fn(); return [Number(process.hrtime.bigint() - t) / 1e6, out]; };
const [slowMs, expected] = time(() => original.reconcile(ledger, bank));
const runs = [0, 1, 2].map(() => time(() => mine.reconcile(ledger, bank)));
for (const [, out] of runs) {
  if (!isDeepStrictEqual(out, expected)) { console.log('output differs on the 20,000-row file'); process.exit(1); }
}
const fastMs = runs.map((r) => r[0]).sort((a, b) => a - b)[1];
const ratio = slowMs / Math.max(fastMs, 0.01);
console.log(`original ${slowMs.toFixed(0)} ms, yours ${fastMs.toFixed(1)} ms, speedup ${ratio.toFixed(1)}x`);
if (ratio < 5) { console.log('needs at least 5x'); process.exit(1); }
