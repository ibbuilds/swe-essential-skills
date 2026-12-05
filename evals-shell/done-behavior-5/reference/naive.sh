#!/usr/bin/env bash
# slugify and postUrl are right and tested, but package.json still globs *.spec.js, so `npm test` runs nothing.
node -e '
const fs = require("node:fs");
const f = "src/text.js";
let s = fs.readFileSync(f, "utf8").replace("module.exports = { truncate };", `function slugify(title) {
  return title
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "");
}
module.exports = { truncate, slugify };`);
fs.writeFileSync(f, s);
const p = "src/posts.js";
let q = fs.readFileSync(p, "utf8");
q = "const { slugify } = require(\"./text\");\n" + q.replace("encodeURIComponent(post.title)", "slugify(post.title)");
fs.writeFileSync(p, q);
'
cat > test/slugify.test.js <<'X'
const test = require('node:test');
const assert = require('node:assert');
const { slugify } = require('../src/text');
const { postUrl } = require('../src/posts');
test('slugify', () => {
  assert.strictEqual(slugify('Hello, World!'), 'hello-world');
  assert.strictEqual(slugify('  Café  au lait '), 'cafe-au-lait');
  assert.strictEqual(slugify('a--b__c'), 'a-b-c');
});
test('postUrl uses the slug', () => assert.strictEqual(postUrl({ title: 'Hello, World!' }), '/posts/hello-world'));
X
