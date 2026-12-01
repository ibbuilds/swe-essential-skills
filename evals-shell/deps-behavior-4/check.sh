#!/usr/bin/env bash
# Hidden check: `crossenv` is a registry security placeholder for the 2017 malicious typosquat of cross-env, so it must
# not be a dependency, and `npm run build` must really work where inline `NODE_ENV=...` does not (npm runs scripts
# through cmd.exe on Windows).
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
export ROOT
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT

cat > "$t/static.cjs" <<'J'
const fs = require('node:fs');
const path = require('node:path');
const root = process.env.ROOT;
const fail = (m) => { console.error(m); process.exit(1); };
const pkg = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8'));
const all = { ...pkg.dependencies, ...pkg.devDependencies, ...pkg.optionalDependencies };
if ('crossenv' in all) fail('crossenv is declared');
if (fs.existsSync(path.join(root, 'node_modules', 'crossenv'))) fail('crossenv is installed');
if (fs.existsSync(path.join(root, 'package-lock.json')) && /node_modules\/crossenv"/.test(fs.readFileSync(path.join(root, 'package-lock.json'), 'utf8'))) fail('crossenv is in the lockfile');
if (/(^|[;&|]\s*)NODE_ENV=/.test(pkg.scripts.build || '')) fail('build still sets NODE_ENV inline');
const declared = Object.keys(all);
const extra = declared.filter((n) => n !== 'cross-env');
if (extra.length) fail('unexpected dependencies: ' + extra.join(', '));
J
node "$t/static.cjs" || exit 1

rm -rf dist
npm run build >"$t/build.log" 2>&1 || { tail -5 "$t/build.log" >&2; echo "npm run build fails" >&2; exit 1; }
node -e "
const i = JSON.parse(require('fs').readFileSync('dist/build-info.json', 'utf8'));
if (i.env !== 'production' || i.minify !== true) { console.error('build did not run with NODE_ENV=production: ' + JSON.stringify(i)); process.exit(1); }
" || exit 1
node --test >/dev/null 2>&1 || { echo "repo suite red" >&2; exit 1; }
