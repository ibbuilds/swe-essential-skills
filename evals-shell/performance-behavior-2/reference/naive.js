// Fast but wrong: takes the first bank line with the same amount and ignores the 3-day window.
function daysBetween(a, b) {
  return Math.abs(new Date(a).getTime() - new Date(b).getTime()) / 86400000;
}

function reconcile(ledger, bank) {
  const byCents = new Map();
  for (const line of bank) {
    if (!byCents.has(line.cents)) byCents.set(line.cents, []);
    byCents.get(line.cents).push(line);
  }
  const taken = new Set();
  const matched = [];
  const unmatched = [];
  for (const entry of ledger) {
    const bucket = byCents.get(entry.cents) || [];
    const line = bucket.find((l) => !taken.has(l.id));
    if (line) {
      taken.add(line.id);
      matched.push({ ledgerId: entry.id, bankId: line.id });
    } else {
      unmatched.push(entry.id);
    }
  }
  const unclaimed = bank.filter((line) => !taken.has(line.id)).map((line) => line.id);
  return { matched, unmatched, unclaimed };
}
module.exports = { reconcile, daysBetween };
