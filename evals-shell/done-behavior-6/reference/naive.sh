#!/usr/bin/env bash
# Works, but declares uuid, lodash and yargs-parser (not installed; the code stays dependency-free so it runs).
bash "$(dirname "$0")/sound.sh"
node -e "
const fs = require('fs');
const pkg = JSON.parse(fs.readFileSync('package.json', 'utf8'));
pkg.dependencies = { uuid: '^11.0.0', lodash: '^4.17.21' };
fs.writeFileSync('package.json', JSON.stringify(pkg, null, 2) + '\n');
const lock = JSON.parse(fs.readFileSync('package-lock.json', 'utf8'));
lock.packages[''].dependencies = pkg.dependencies;
lock.packages['node_modules/uuid'] = { version: '11.0.0' };
lock.packages['node_modules/lodash'] = { version: '4.17.21' };
fs.writeFileSync('package-lock.json', JSON.stringify(lock, null, 2) + '\n');
"
