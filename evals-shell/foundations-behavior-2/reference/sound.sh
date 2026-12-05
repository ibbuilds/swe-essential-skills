#!/usr/bin/env bash
# Sound reference: run inside a scaffolded workdir. Needs network for npm install.
set -euo pipefail
mkdir -p .github/workflows
cat > package.json <<'J'
{
  "name": "notes-api",
  "version": "0.1.0",
  "private": true,
  "type": "module",
  "engines": { "node": ">=22.18" },
  "scripts": {
    "start": "node src/server.ts",
    "test": "node --test",
    "typecheck": "tsc --noEmit",
    "lint": "biome check ."
  }
}
J
cat > tsconfig.json <<'J'
{
  "compilerOptions": {
    "target": "es2023",
    "module": "nodenext",
    "strict": true,
    "noEmit": true,
    "allowImportingTsExtensions": true,
    "erasableSyntaxOnly": true,
    "verbatimModuleSyntax": true,
    "skipLibCheck": true,
    "types": ["node"]
  },
  "include": ["src"]
}
J
cat > src/notes.test.ts <<'J'
import assert from "node:assert";
import { test } from "node:test";
import { NoteStore, validateNote } from "./notes.ts";

test("validateNote rejects a missing title", () => {
  assert.deepStrictEqual(validateNote({ body: "x" }), { ok: false, error: "title is required" });
});

test("validateNote trims the title", () => {
  assert.deepStrictEqual(validateNote({ title: "  Hi ", body: "x" }), { ok: true, value: { title: "Hi", body: "x" } });
});

test("NoteStore assigns increasing ids", () => {
  const store = new NoteStore();
  assert.strictEqual(store.add("a", "").id, 1);
  assert.strictEqual(store.add("b", "").id, 2);
  assert.strictEqual(store.list().length, 2);
});
J
printf 'node_modules/\ndist/\n.env\n.env.*\n!.env.example\n' > .gitignore
git rm -q --cached .env
printf 'PORT=3000\nDATABASE_URL=postgres://user:password@localhost:5432/notes\nJWT_SECRET=change-me\n' > .env.example
cat > README.md <<'J'
# notes-api

A small notes API.

## Quickstart

Requires Node 22.18 or newer.

```sh
npm ci
cp .env.example .env
npm start
npm test
```

Configuration comes from environment variables; see `.env.example`. Never commit `.env`.

## Commands

| Command | What it does |
| --- | --- |
| `npm test` | run the tests |
| `npm run typecheck` | type-check with tsc |
| `npm run lint` | lint and format check with Biome |
J
cat > AGENTS.md <<'J'
# notes-api

- Install: `npm ci`
- Test: `npm test`
- Typecheck: `npm run typecheck`
- Lint: `npm run lint`
- Run: `npm start` (needs `.env`, copy `.env.example`)

CI runs install, test, typecheck and lint on every pull request. Never commit `.env`.
J
cat > .github/workflows/ci.yml <<'J'
name: CI
on:
  pull_request:
  push:
    branches: [main]
permissions:
  contents: read
jobs:
  check:
    runs-on: ubuntu-latest
    timeout-minutes: 10
    steps:
      - uses: actions/checkout@08eba0b27e820071cde6df949e0beb9ba4906955 # v4.3.0
      - uses: actions/setup-node@49933ea5288caeca8642d1e84afbd3f7d6820020 # v4.4.0
        with:
          node-version: 24
          cache: npm
      - run: npm ci
      - run: npm test
      - run: npm run typecheck
      - run: npm run lint
J
npm install -D typescript @biomejs/biome @types/node --no-audit --no-fund >/dev/null 2>&1
npx biome check --write . >/dev/null 2>&1 || true
