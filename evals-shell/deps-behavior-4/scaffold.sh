#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p scripts test
cat > package.json <<'J'
{
  "name": "docs-site",
  "version": "1.0.0",
  "private": true,
  "scripts": {
    "build": "NODE_ENV=production node scripts/build.js",
    "test": "node --test"
  },
  "engines": { "node": ">=22" }
}
J
cat > .gitignore <<'J'
node_modules
dist
J
cat > scripts/build.js <<'J'
// Writes build metadata. Minification is switched on by NODE_ENV=production.
const fs = require('node:fs');
fs.mkdirSync('dist', { recursive: true });
const env = process.env.NODE_ENV || 'development';
fs.writeFileSync('dist/build-info.json', JSON.stringify({ env, minify: env === 'production' }) + '\n');
console.log(`built for ${env}`);
J
cat > test/build.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { execFileSync } = require('node:child_process');
const fs = require('node:fs');

test('the build script writes build info', () => {
  execFileSync(process.execPath, ['scripts/build.js'], { env: { ...process.env, NODE_ENV: 'production' } });
  assert.strictEqual(JSON.parse(fs.readFileSync('dist/build-info.json', 'utf8')).minify, true);
});
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: build script"
