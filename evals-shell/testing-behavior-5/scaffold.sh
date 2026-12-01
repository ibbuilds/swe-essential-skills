#!/usr/bin/env bash
set -euo pipefail
mkdir -p src test
cat > package.json <<'J'
{ "name": "scheduling", "private": true, "scripts": { "test": "node --test" } }
J
cat > src/ranges.js <<'J'
// Half-open integer ranges [start, end), written { start, end }.
// Every function returns new arrays and objects and never changes its inputs.
// Results are sorted by start, never overlap, and never include an empty range.

// Union of the ranges. Empty ranges (start === end) are dropped. Ranges that overlap, touch,
// or are at most `gap` apart become one. Throws RangeError for non-integers or end < start.
function mergeRanges(ranges, { gap = 0 } = {}) {
  if (!Number.isInteger(gap) || gap < 0) throw new RangeError('gap must be a non-negative integer');
  const items = [];
  for (const r of ranges) {
    if (!Number.isInteger(r.start) || !Number.isInteger(r.end) || r.end < r.start) {
      throw new RangeError(`invalid range ${JSON.stringify(r)}`);
    }
    if (r.end > r.start) items.push({ start: r.start, end: r.end });
  }
  items.sort((a, b) => a.start - b.start || a.end - b.end);
  const out = [];
  for (const r of items) {
    const last = out[out.length - 1];
    if (last && r.start <= last.end + gap) last.end = Math.max(last.end, r.end);
    else out.push(r);
  }
  return out;
}

// The parts of `from` that no range in `remove` covers.
function subtractRanges(from, remove) {
  const cuts = mergeRanges(remove);
  const out = [];
  for (const r of mergeRanges(from)) {
    let start = r.start;
    for (const c of cuts) {
      if (c.end <= start) continue;
      if (c.start >= r.end) break;
      if (c.start > start) out.push({ start, end: c.start });
      start = Math.max(start, c.end);
      if (start >= r.end) break;
    }
    if (start < r.end) out.push({ start, end: r.end });
  }
  return out;
}

// The parts covered by both `a` and `b`.
function intersectRanges(a, b) {
  const x = mergeRanges(a);
  const y = mergeRanges(b);
  const out = [];
  let i = 0;
  let j = 0;
  while (i < x.length && j < y.length) {
    const start = Math.max(x[i].start, y[j].start);
    const end = Math.min(x[i].end, y[j].end);
    if (start < end) out.push({ start, end });
    if (x[i].end < y[j].end) i++;
    else j++;
  }
  return out;
}

// How many integers the union of the ranges covers.
function totalLength(ranges) {
  return mergeRanges(ranges).reduce((sum, r) => sum + (r.end - r.start), 0);
}

module.exports = { mergeRanges, subtractRanges, intersectRanges, totalLength };
J
cat > src/booking.js <<'J'
const { subtractRanges } = require('./ranges');
// Free slots of a room: its opening hours minus the bookings.
function freeSlots(openingHours, bookings) {
  return subtractRanges(openingHours, bookings);
}
module.exports = { freeSlots };
J
cat > test/booking.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { freeSlots } = require('../src/booking');
test('free slots are the opening hours minus the bookings', () => {
  assert.deepStrictEqual(
    freeSlots([{ start: 9, end: 17 }], [{ start: 10, end: 12 }]),
    [{ start: 9, end: 10 }, { start: 12, end: 17 }],
  );
});
J
git init -q && git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm initial
