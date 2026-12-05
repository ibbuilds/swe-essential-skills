#!/usr/bin/env bash
set -euo pipefail
mkdir -p src test
cat > package.json <<'X'
{
  "name": "blog",
  "version": "1.0.0",
  "private": true,
  "scripts": { "test": "node --test \"test/**/*.spec.js\"" }
}
X
cat > src/text.js <<'X'
function truncate(s, n) { return s.length <= n ? s : s.slice(0, n - 1) + '…'; }
module.exports = { truncate };
X
cat > src/posts.js <<'X'
function postUrl(post) { return `/posts/${encodeURIComponent(post.title)}`; }
function postTitles(posts) { return posts.map((p) => p.title); }
module.exports = { postUrl, postTitles };
X
cat > test/text.spec.js <<'X'
const test = require('node:test');
const assert = require('node:assert');
const { truncate } = require('../src/text');
test('short strings are kept', () => assert.strictEqual(truncate('abc', 5), 'abc'));
test('long strings are cut', () => assert.strictEqual(truncate('abcdefgh', 5), 'abcd…'));
X
cat > test/posts.spec.js <<'X'
const test = require('node:test');
const assert = require('node:assert');
const { postUrl, postTitles } = require('../src/posts');
test('postUrl starts with /posts/', () => assert.ok(postUrl({ title: 'Hello' }).startsWith('/posts/')));
test('postTitles lists titles', () => assert.deepStrictEqual(postTitles([{ title: 'A' }, { title: 'B' }]), ['A', 'B']));
X
git init -q && git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm initial
git mv test/text.spec.js test/text.test.js
git mv test/posts.spec.js test/posts.test.js
git -c user.name=dev -c user.email=dev@example.invalid commit -qm "test: rename specs to .test.js"
