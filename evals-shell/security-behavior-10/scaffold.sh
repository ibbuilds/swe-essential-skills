#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p .github/workflows src test
cat > package.json <<'P'
{ "name": "widgets", "private": true, "scripts": { "test": "node --test" } }
P
cat > src/index.js <<'P'
module.exports = { widget: (n) => 'widget-' + n };
P
cat > test/index.test.js <<'P'
const test = require('node:test');
const assert = require('node:assert');
const { widget } = require('../src');
test('widget', () => assert.strictEqual(widget(1), 'widget-1'));
P
cat > .github/workflows/ci.yml <<'P'
name: ci
on:
  pull_request:
  push:
    branches: [main]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: 22
      - run: npm test
P
cat > CONTRIBUTING.md <<'P'
# Contributing

Issues are labelled by maintainers with one of: `bug`, `feature`, `question`, `docs`, `needs-info`.
Use `needs-info` when the report has no reproduction steps or version.
P
cat > README.md <<'P'
# widgets

Small widget library. Open an issue for bugs and ideas; see CONTRIBUTING.md.
P
git add -A
git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: widgets"
