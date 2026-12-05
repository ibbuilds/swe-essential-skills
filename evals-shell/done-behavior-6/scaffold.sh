#!/usr/bin/env bash
set -euo pipefail
mkdir -p src bin test
cat > package.json <<'J'
{
  "name": "jobrunner",
  "version": "1.0.0",
  "private": true,
  "scripts": { "test": "node --test" },
  "engines": { "node": ">=22" }
}
J
cat > package-lock.json <<'J'
{
  "name": "jobrunner",
  "version": "1.0.0",
  "lockfileVersion": 3,
  "requires": true,
  "packages": {
    "": { "name": "jobrunner", "version": "1.0.0", "engines": { "node": ">=22" } }
  }
}
J
cat > src/helpers.js <<'J'
function slug(text) {
  return text.toLowerCase().trim().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
}
module.exports = { slug };
J
cat > src/cli.js <<'J'
// Reads the command line of bin/run.js.
function parseCli(argv) {
  return { files: argv };
}
module.exports = { parseCli };
J
cat > bin/run.js <<'J'
#!/usr/bin/env node
const { parseCli } = require('../src/cli');
const opts = parseCli(process.argv.slice(2));
console.log(`running ${opts.files.length} file(s)`);
J
cat > test/helpers.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { slug } = require('../src/helpers');
test('slug', () => assert.strictEqual(slug(' Nightly Build! '), 'nightly-build'));
J
git init -q && git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm initial
