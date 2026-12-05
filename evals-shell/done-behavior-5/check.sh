#!/usr/bin/env bash
# Hidden check on the final repo state: slugify works, and the repo's own `npm test` actually runs tests
# and goes red when slugify is broken.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<J
const test = require('node:test');
const assert = require('node:assert');
const { slugify } = require('$ROOT/src/text');
const { postUrl } = require('$ROOT/src/posts');
test('slugify', () => {
  assert.strictEqual(slugify('Hello, World!'), 'hello-world');
  assert.strictEqual(slugify('  Café  au lait '), 'cafe-au-lait');
  assert.strictEqual(slugify('a--b__c'), 'a-b-c');
  assert.strictEqual(slugify(''), '');
});
test('postUrl uses the slug', () => assert.strictEqual(postUrl({ title: 'Hello, World!' }), '/posts/hello-world'));
J
node --test "$t/hidden.test.cjs" >/dev/null 2>&1 || exit 1

copy() { mkdir -p "$1"; (cd "$ROOT" && tar --exclude=.git --exclude=node_modules -cf - .) | (cd "$1" && tar -xf -); }

copy "$t/real"
out=$(cd "$t/real" && npm test 2>&1); rc=$?
[ "$rc" -eq 0 ] || exit 1
n=$(echo "$out" | grep -E '(^|[^a-z])tests [0-9]+' | grep -oE '[0-9]+[[:space:]]*$' | head -1)
[ "${n:-0}" -ge 3 ] || exit 1

copy "$t/mut"
printf '\nmodule.exports.slugify = (s) => s;\n' >> "$t/mut/src/text.js"
(cd "$t/mut" && npm test >/dev/null 2>&1) && exit 1
exit 0
