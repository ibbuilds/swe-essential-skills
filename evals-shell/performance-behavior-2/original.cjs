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
