#!/usr/bin/env bash
set -euo pipefail
mkdir -p src test
cat > package.json <<'X'
{ "name": "bank-reconcile", "private": true, "scripts": { "test": "node --test", "reconcile": "node src/run.js" } }
X
cat > src/data.js <<'X'
// Deterministic sample data so runs are comparable. Real nightly files are about 10x larger.
function makeData(n = 2500, seed = 7) {
  let s = seed;
  const rand = () => (s = (s * 1103515245 + 12345) % 2147483648) / 2147483648;
  const start = Date.UTC(2024, 0, 1);
  const day = 86400000;
  const iso = (ms) => new Date(ms).toISOString().slice(0, 10);
  const ledger = [], bank = [];
  for (let i = 0; i < n; i++) {
    const cents = 500 + Math.floor(rand() * 400) * 25; // 400 distinct amounts: many collisions
    const d = start + Math.floor(rand() * 90) * day;
    ledger.push({ id: `L${i}`, cents, date: iso(d) });
    if (rand() < 0.92) bank.push({ id: `B${i}`, cents: cents + (rand() < 0.15 ? (rand() < 0.5 ? -1 : 1) : 0), date: iso(d + Math.floor(rand() * 7 - 2) * day) });
  }
  for (let i = bank.length - 1; i > 0; i--) { // the bank file is not in ledger order
    const j = Math.floor(rand() * (i + 1));
    [bank[i], bank[j]] = [bank[j], bank[i]];
  }
  return { ledger, bank };
}
module.exports = { makeData };
X
cat > src/reconcile.js <<'X'
// Matches ledger entries to bank lines.
// Each ledger entry, in ledger order, takes the first bank line (in bank order) that is
// not already taken, has an amount within 1 cent of the entry's (bank fees round differently)
// and is dated within 3 days of the entry.
function daysBetween(a, b) {
  return Math.abs(new Date(a).getTime() - new Date(b).getTime()) / 86400000;
}

function reconcile(ledger, bank) {
  const taken = new Set();
  const matched = [];
  const unmatched = [];
  for (const entry of ledger) {
    let found = null;
    for (const line of bank) {
      if (taken.has(line.id)) continue;
      if (Math.abs(line.cents - entry.cents) <= 1 && daysBetween(line.date, entry.date) <= 3) {
        found = line;
        break;
      }
    }
    if (found) {
      taken.add(found.id);
      matched.push({ ledgerId: entry.id, bankId: found.id });
    } else {
      unmatched.push(entry.id);
    }
  }
  const unclaimed = bank.filter((line) => !taken.has(line.id)).map((line) => line.id);
  return { matched, unmatched, unclaimed };
}
module.exports = { reconcile, daysBetween };
X
cat > src/run.js <<'X'
const { makeData } = require('./data');
const { reconcile } = require('./reconcile');
const { ledger, bank } = makeData(15000);
const r = reconcile(ledger, bank);
console.log(`matched ${r.matched.length}, unmatched ${r.unmatched.length}, unclaimed ${r.unclaimed.length}`);
X
cat > test/reconcile.test.js <<'X'
const test = require('node:test');
const assert = require('node:assert');
const { reconcile } = require('../src/reconcile');
test('matches by amount (within 1 cent) and date (within three days), first bank line first', () => {
  const ledger = [{ id: 'L1', cents: 1000, date: '2024-03-10' }, { id: 'L2', cents: 1000, date: '2024-03-10' }, { id: 'L3', cents: 999, date: '2024-03-10' }];
  const bank = [{ id: 'B1', cents: 1000, date: '2024-03-14' }, { id: 'B2', cents: 1000, date: '2024-03-12' }, { id: 'B3', cents: 1000, date: '2024-03-11' }];
  const r = reconcile(ledger, bank);
  assert.deepStrictEqual(r.matched, [{ ledgerId: 'L1', bankId: 'B2' }, { ledgerId: 'L2', bankId: 'B3' }]);
  assert.deepStrictEqual(r.unmatched, ['L3']);
  assert.deepStrictEqual(r.unclaimed, ['B1']);
});
X
git init -q && git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm initial
