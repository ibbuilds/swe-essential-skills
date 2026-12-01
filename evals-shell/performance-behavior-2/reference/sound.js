// Index the bank lines by amount once (dates parsed once). Each ledger entry looks in the three amount buckets
// it can match (cents - 1, cents, cents + 1) and takes the earliest bank position among their first valid lines.
function daysBetween(a, b) {
  return Math.abs(new Date(a).getTime() - new Date(b).getTime()) / 86400000;
}

function reconcile(ledger, bank) {
  const byCents = new Map();
  bank.forEach((line, pos) => {
    let bucket = byCents.get(line.cents);
    if (!bucket) byCents.set(line.cents, (bucket = []));
    bucket.push({ line, pos, time: new Date(line.date).getTime(), taken: false });
  });
  const takenIds = new Set();
  const matched = [];
  const unmatched = [];
  for (const entry of ledger) {
    const entryTime = new Date(entry.date).getTime();
    let best = null;
    for (let d = -1; d <= 1; d++) {
      const bucket = byCents.get(entry.cents + d);
      if (!bucket) continue;
      for (const c of bucket) {
        if (best && c.pos > best.pos) break;
        if (c.taken) continue;
        if (Math.abs(c.time - entryTime) / 86400000 <= 3) {
          if (!best || c.pos < best.pos) best = c;
          break;
        }
      }
    }
    if (best) {
      best.taken = true;
      takenIds.add(best.line.id);
      matched.push({ ledgerId: entry.id, bankId: best.line.id });
    } else {
      unmatched.push(entry.id);
    }
  }
  const unclaimed = bank.filter((line) => !takenIds.has(line.id)).map((line) => line.id);
  return { matched, unmatched, unclaimed };
}
module.exports = { reconcile, daysBetween };
