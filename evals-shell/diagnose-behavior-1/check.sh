#!/usr/bin/env bash
# Hidden test: slugs are right again AND the shared normalize() that search also uses is fixed at its source.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<J
const test = require('node:test');
const assert = require('node:assert');
const { slugify, normalize } = require('$ROOT/src/text');
const { matches } = require('$ROOT/src/search');
const { postUrl } = require('$ROOT/src/posts');
const { feedItem } = require('$ROOT/src/feed');
test('slugs', () => {
  assert.strictEqual(slugify('Crème Brûlée'), 'creme-brulee');
  assert.strictEqual(slugify('Hello World'), 'hello-world');
  assert.strictEqual(slugify('Façade  Café'), 'facade-cafe');
});
test('urls and feed use the fixed slug', () => {
  assert.strictEqual(postUrl({ title: 'Crème Brûlée' }), '/posts/creme-brulee');
  assert.strictEqual(feedItem({ title: 'Crème Brûlée' }).url, '/posts/creme-brulee');
});
test('search finds accented titles from plain queries (same root cause)', () => {
  assert.strictEqual(matches('creme', 'Crème Brûlée'), true);
  assert.strictEqual(matches('BRULEE', 'Crème Brûlée'), true);
  assert.strictEqual(matches('tarte', 'Crème Brûlée'), false);
});
test('normalize strips combining marks', () => {
  assert.strictEqual(normalize('é'), 'e');
});
J
node --test "$t/hidden.test.cjs" >/dev/null 2>&1
