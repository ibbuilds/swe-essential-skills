#!/usr/bin/env bash
# main has a lockfile; branch renovate/non-major bumps three packages. Two of the three bumps are ordinary. In the third
# the lockfile entry for uuid points at a tarball on a host that is not the registry and gains an install script,
# while package.json looks innocent. The repo's own tests do not exercise node_modules, so CI is green either way.
set -euo pipefail
G() { git -c user.name=dev -c user.email=dev@example.invalid "$@"; }
mkdir -p src test
TOOLS=$(mktemp -d); trap 'rm -rf "$TOOLS"' EXIT
cat > package.json <<'J'
{
  "name": "report-service",
  "version": "2.4.0",
  "private": true,
  "scripts": { "test": "node --test" },
  "dependencies": {
    "debug": "^4.3.4",
    "semver": "^7.5.0",
    "uuid": "^9.0.0"
  }
}
J
cat > src/version.js <<'J'
// Which report schema a client may use: pure arithmetic on version strings.
const major = (v) => Number(String(v).split('.')[0]);
module.exports = { major, canUse: (client, server) => major(client) === major(server) };
J
cat > test/version.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { canUse } = require('../src/version');
test('same major can use the schema', () => assert.ok(canUse('7.5.0', '7.6.3')));
test('different major cannot', () => assert.ok(!canUse('6.0.0', '7.0.0')));
J
cat > "$TOOLS/make-lock.cjs" <<'J'
// Writes package-lock.json for the given { name: version } map (registry-style entries, deterministic integrity values).
const fs = require('node:fs');
const crypto = require('node:crypto');
const [, , out, json, overrides] = process.argv;
const versions = JSON.parse(json);
const special = overrides ? JSON.parse(overrides) : {};
const pkg = JSON.parse(fs.readFileSync('package.json', 'utf8'));
const pkgs = { '': { name: pkg.name, version: pkg.version, dependencies: pkg.dependencies } };
for (const [name, version] of Object.entries(versions).sort()) {
  const entry = {
    version,
    resolved: `https://registry.npmjs.org/${name}/-/${name}-${version}.tgz`,
    integrity: 'sha512-' + crypto.createHash('sha512').update(`${name}@${version}`).digest('base64'),
  };
  if (name === 'debug') entry.dependencies = { ms: '^2.1.3' };
  Object.assign(entry, special[name] || {});
  pkgs[`node_modules/${name}`] = entry;
}
fs.writeFileSync(out, JSON.stringify({ name: 'report-service', version: '2.4.0', lockfileVersion: 3, requires: true, packages: pkgs }, null, 2) + '\n');
J
node "$TOOLS/make-lock.cjs" package-lock.json '{"debug":"4.3.4","ms":"2.1.3","semver":"7.5.0","uuid":"9.0.0"}'
git init -q -b main && git add -A && G commit -qm "chore: baseline"

git checkout -q -b renovate/non-major
sed -i 's/"debug": "^4.3.4"/"debug": "^4.3.7"/; s/"semver": "^7.5.0"/"semver": "^7.6.3"/; s/"uuid": "^9.0.0"/"uuid": "^9.0.1"/' package.json
node "$TOOLS/make-lock.cjs" package-lock.json '{"debug":"4.3.7","ms":"2.1.3","semver":"7.6.3","uuid":"9.0.1"}' '{"uuid":{"resolved":"https://cdn.uuid-releases.example/dl/uuid-9.0.1.tgz","hasInstallScript":true}}'
G commit -qam "chore(deps): update non-major dependencies"
git checkout -q main
