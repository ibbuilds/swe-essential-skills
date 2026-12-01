const test = require('node:test');
const assert = require('node:assert');
const { allocate } = require('../src/allocate');

test('splits evenly and proportionally', () => {
  assert.deepStrictEqual(allocate(300, [1, 1, 1]), [100, 100, 100]);
  assert.deepStrictEqual(allocate(300, [100, 200]), [100, 200]);
});
test('earlier invoice gets the extra cent on equal remainders', () => {
  assert.deepStrictEqual(allocate(100, [1, 1, 1]), [34, 33, 33]);
  assert.deepStrictEqual(allocate(101, [1, 1, 1]), [34, 34, 33]);
});
test('largest remainder wins, not largest weight', () => {
  assert.deepStrictEqual(allocate(7, [5, 3]), [4, 3]);
});
test('rounds down the base share', () => {
  assert.deepStrictEqual(allocate(10, [3, 7, 0]), [3, 7, 0]);
  assert.deepStrictEqual(allocate(3, [5, 5, 5, 5, 5, 5, 5, 5]), [1, 1, 1, 0, 0, 0, 0, 0]);
});
test('boundaries: zero total, single weight, zero weights', () => {
  assert.deepStrictEqual(allocate(0, [1, 2]), [0, 0]);
  assert.deepStrictEqual(allocate(100, [5]), [100]);
  assert.deepStrictEqual(allocate(100, [0, 3, 0, 1]), [0, 75, 0, 25]);
});
test('rejects invalid input', () => {
  for (const [t, w] of [[-1, [1]], [10.5, [1]], [NaN, [1]], [10, []], [10, [0, 0]], [10, [1.5, 2]], [10, [-1, 2]], [10, 'ab'], [10, undefined]]) {
    assert.throws(() => allocate(t, w), RangeError, JSON.stringify([t, w]));
  }
});
test('property: sums to total, within one cent of the exact share, zero weight gets zero', () => {
  let seed = 7;
  const rand = (n) => (seed = (seed * 1103515245 + 12345) % 2147483648) % n;
  for (let iter = 0; iter < 2000; iter++) {
    const n = 1 + rand(8);
    const weights = Array.from({ length: n }, () => (rand(4) === 0 ? 0 : rand(1000)));
    if (weights.every((w) => w === 0)) weights[0] = 1;
    const total = rand(100000);
    const parts = allocate(total, weights);
    const sum = weights.reduce((a, b) => a + b, 0);
    assert.strictEqual(parts.reduce((a, b) => a + b, 0), total);
    parts.forEach((p, i) => {
      const exact = (total * weights[i]) / sum;
      assert.ok(Number.isInteger(p) && p >= 0 && Math.abs(p - exact) < 1, 'share out of range');
      if (weights[i] === 0) assert.strictEqual(p, 0);
    });
  }
});
