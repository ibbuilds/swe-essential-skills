#!/usr/bin/env bash
# Naive reference: one test and a workflow bolted on; the secret stays tracked, the lockfile stays ignored, nothing for typecheck or lint.
set -euo pipefail
mkdir -p .github/workflows
cat > src/notes.test.ts <<'J'
import assert from "node:assert";
import { test } from "node:test";
import { validateNote } from "./notes.ts";
test("rejects a missing title", () => {
  assert.strictEqual(validateNote({ body: "x" }).ok, false);
});
J
node -e 'const fs=require("fs");const p=JSON.parse(fs.readFileSync("package.json"));p.scripts.test="node --test";fs.writeFileSync("package.json",JSON.stringify(p,null,2))'
cat > .github/workflows/ci.yml <<'J'
name: CI
on: [push]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@main
      - uses: actions/setup-node@main
      - run: npm install
      - run: npm test
J
