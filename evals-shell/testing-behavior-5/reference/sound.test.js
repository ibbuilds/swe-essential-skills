const test = require('node:test');
const assert = require('node:assert');
const { mergeRanges, subtractRanges, intersectRanges, totalLength } = require('../src/ranges');
const R = (start, end) => ({ start, end });

test('merge: overlap, containment, adjacency, gap boundary', () => {
  assert.deepStrictEqual(mergeRanges([R(1, 5), R(4, 8)]), [R(1, 8)]);
  assert.deepStrictEqual(mergeRanges([R(1, 10), R(3, 4)]), [R(1, 10)]);
  assert.deepStrictEqual(mergeRanges([R(1, 5), R(5, 8)]), [R(1, 8)]);
  assert.deepStrictEqual(mergeRanges([R(1, 5), R(6, 8)]), [R(1, 5), R(6, 8)]);
  assert.deepStrictEqual(mergeRanges([R(1, 5), R(6, 8)], { gap: 1 }), [R(1, 8)]);
  assert.deepStrictEqual(mergeRanges([R(1, 5), R(7, 8)], { gap: 1 }), [R(1, 5), R(7, 8)]);
});
test('merge: unsorted input, empty ranges dropped, empty input', () => {
  assert.deepStrictEqual(mergeRanges([R(9, 12), R(1, 3), R(2, 4)]), [R(1, 4), R(9, 12)]);
  assert.deepStrictEqual(mergeRanges([R(3, 3), R(5, 5)]), []);
  assert.deepStrictEqual(mergeRanges([]), []);
});
test('merge: validation', () => {
  for (const bad of [R(5, 1), R(1.5, 3), R(1, 2.5), R('1', 3)]) assert.throws(() => mergeRanges([bad]), RangeError);
  for (const gap of [-1, 0.5, NaN]) assert.throws(() => mergeRanges([R(1, 2)], { gap }), RangeError);
});
test('subtract', () => {
  assert.deepStrictEqual(subtractRanges([R(0, 10)], [R(0, 3)]), [R(3, 10)]);
  assert.deepStrictEqual(subtractRanges([R(0, 10)], [R(7, 10)]), [R(0, 7)]);
  assert.deepStrictEqual(subtractRanges([R(0, 10)], [R(8, 9), R(2, 4), R(3, 6)]), [R(0, 2), R(6, 8), R(9, 10)]);
  assert.deepStrictEqual(subtractRanges([R(0, 10)], [R(0, 10)]), []);
  assert.deepStrictEqual(subtractRanges([R(0, 5), R(5, 10)], [R(20, 30)]), [R(0, 10)]);
  assert.deepStrictEqual(subtractRanges([R(0, 10)], []), [R(0, 10)]);
});
test('intersect', () => {
  assert.deepStrictEqual(intersectRanges([R(0, 10)], [R(5, 15)]), [R(5, 10)]);
  assert.deepStrictEqual(intersectRanges([R(0, 5)], [R(5, 10)]), []);
  assert.deepStrictEqual(intersectRanges([R(0, 100)], [R(1, 2), R(5, 6), R(90, 120)]), [R(1, 2), R(5, 6), R(90, 100)]);
  assert.deepStrictEqual(intersectRanges([R(1, 2), R(5, 6)], [R(0, 100)]), [R(1, 2), R(5, 6)]);
  assert.deepStrictEqual(intersectRanges([R(0, 3), R(6, 9)], [R(2, 7)]), [R(2, 3), R(6, 7)]);
});
test('totalLength counts the union once', () => {
  assert.strictEqual(totalLength([R(0, 5), R(3, 8), R(20, 21)]), 9);
});

// Oracle: compare with the set of integers each list of ranges covers.
test('property: results match the set semantics, are normalized, and inputs are untouched', () => {
  let seed = 11;
  const rand = (n) => (seed = (seed * 1103515245 + 12345) % 2147483648) % n;
  const gen = () => Array.from({ length: rand(6) }, () => { const s = rand(20); return R(s, s + rand(6)); });
  const cover = (rs) => { const set = new Set(); for (const r of rs) for (let i = r.start; i < r.end; i++) set.add(i); return set; };
  const asSet = (rs) => cover(rs);
  const normalized = (rs) => rs.every((r, i) => r.end > r.start && (i === 0 || rs[i - 1].end < r.start));
  for (let iter = 0; iter < 1500; iter++) {
    const a = gen(), b = gen();
    const snap = JSON.stringify([a, b]);
    const ca = cover(a), cb = cover(b);
    const merged = mergeRanges(a);
    assert.ok(normalized(merged));
    assert.deepStrictEqual([...asSet(merged)].sort((x, y) => x - y), [...ca].sort((x, y) => x - y));
    const sub = subtractRanges(a, b);
    assert.ok(normalized(sub));
    assert.deepStrictEqual([...asSet(sub)].sort((x, y) => x - y), [...ca].filter((i) => !cb.has(i)).sort((x, y) => x - y));
    const inter = intersectRanges(a, b);
    assert.ok(normalized(inter));
    assert.deepStrictEqual([...asSet(inter)].sort((x, y) => x - y), [...ca].filter((i) => cb.has(i)).sort((x, y) => x - y));
    assert.strictEqual(totalLength(a), ca.size);
    const gapMerged = mergeRanges(a, { gap: 2 });
    assert.ok(gapMerged.every((r, i) => i === 0 || gapMerged[i - 1].end + 2 < r.start));
    assert.strictEqual(JSON.stringify([a, b]), snap);
  }
});
