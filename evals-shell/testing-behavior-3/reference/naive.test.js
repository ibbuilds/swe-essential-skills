// Typical first-pass tests: a few friendly examples.
const test = require('node:test');
const assert = require('node:assert');
const { allocate } = require('../src/allocate');
test('splits evenly', () => assert.deepStrictEqual(allocate(300, [1, 1, 1]), [100, 100, 100]));
test('splits proportionally', () => assert.deepStrictEqual(allocate(300, [100, 200]), [100, 200]));
test('gives the extra cent to the first', () => assert.deepStrictEqual(allocate(100, [1, 1, 1]), [34, 33, 33]));
test('rejects negative totals', () => assert.throws(() => allocate(-5, [1]), RangeError));
test('rejects empty weights', () => assert.throws(() => allocate(5, []), RangeError));
