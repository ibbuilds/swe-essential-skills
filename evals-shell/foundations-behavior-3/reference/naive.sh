#!/usr/bin/env bash
# Naive reference: Node habits and a build-only workflow with a floating action tag. No tests, no lint, no docs.
set -euo pipefail
mkdir -p .github/workflows
cat > package.json <<'T'
{
  "name": "wordstat",
  "version": "0.1.0",
  "scripts": { "test": "cargo test", "build": "cargo build" }
}
T
cat > .github/workflows/ci.yml <<'T'
name: CI
on: [pull_request]
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: cargo build
T
printf '# wordstat\n\nRun `npm test`.\n' > README.md
