#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'J'
{ "name": "board-ui", "private": true, "scripts": { "test": "node --test" } }
J
cat > src/tasks-api.js <<'J'
// Real save call used by the board page in the browser.
async function updateTitle(id, title) {
  const res = await fetch('/api/tasks/' + encodeURIComponent(id), {
    method: 'PATCH',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ title }),
  });
  if (!res.ok) throw new Error('Could not save the task (status ' + res.status + ')');
  return res.json();
}
module.exports = { updateTitle };
J
cat > src/titles.js <<'J'
function cleanTitle(raw) {
  return String(raw).trim().replace(/\s+/g, ' ');
}
module.exports = { cleanTitle };
J
cat > test/titles.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { cleanTitle } = require('../src/titles');
test('collapses whitespace', () => assert.strictEqual(cleanTitle('  a   b '), 'a b'));
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: tasks api and title cleanup"
