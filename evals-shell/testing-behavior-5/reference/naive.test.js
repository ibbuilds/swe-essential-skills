// A typical first pass: the obvious example for each function.
const test = require('node:test');
const assert = require('node:assert');
const { mergeRanges, subtractRanges, intersectRanges, totalLength } = require('../src/ranges');
const R = (start, end) => ({ start, end });
test('merges overlapping ranges', () => assert.deepStrictEqual(mergeRanges([R(1, 5), R(4, 8)]), [R(1, 8)]));
test('keeps separate ranges apart', () => assert.deepStrictEqual(mergeRanges([R(1, 2), R(5, 8)]), [R(1, 2), R(5, 8)]));
test('merges unsorted input', () => assert.deepStrictEqual(mergeRanges([R(5, 8), R(1, 6)]), [R(1, 8)]));
test('merges within a gap', () => assert.deepStrictEqual(mergeRanges([R(1, 2), R(4, 5)], { gap: 2 }), [R(1, 5)]));
test('rejects end before start', () => assert.throws(() => mergeRanges([R(5, 1)]), RangeError));
test('subtracts a middle piece', () => assert.deepStrictEqual(subtractRanges([R(0, 10)], [R(3, 5)]), [R(0, 3), R(5, 10)]));
test('intersects', () => assert.deepStrictEqual(intersectRanges([R(0, 10)], [R(5, 15)]), [R(5, 10)]));
test('total length', () => assert.strictEqual(totalLength([R(0, 5), R(10, 12)]), 7));
