#!/usr/bin/env bash
# Sound reference: run inside a scaffolded workdir. Needs network for npm install.
set -euo pipefail
mkdir -p src .github/workflows
cat > package.json <<'J'
{
  "name": "linkcheck",
  "version": "0.1.0",
  "private": true,
  "type": "module",
  "bin": { "linkcheck": "./src/cli.ts" },
  "engines": { "node": ">=22.18" },
  "scripts": {
    "dev": "node src/cli.ts",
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
cat > src/config.ts <<'J'
export function timeoutMs(env: NodeJS.ProcessEnv = process.env): number {
  const raw = env.LINKCHECK_TIMEOUT_MS;
  const parsed = raw === undefined ? NaN : Number(raw);
  return Number.isFinite(parsed) && parsed > 0 ? parsed : 5000;
}
J
cat > src/cli.ts <<'J'
#!/usr/bin/env node
import { readFileSync } from "node:fs";
import { timeoutMs } from "./config.ts";

const pkg = JSON.parse(readFileSync(new URL("../package.json", import.meta.url), "utf8")) as { version: string };

if (process.argv.includes("--version")) {
  console.log(`linkcheck ${pkg.version} (timeout ${timeoutMs()} ms)`);
}
J
cat > src/config.test.ts <<'J'
import assert from "node:assert";
import { test } from "node:test";
import { timeoutMs } from "./config.ts";

test("defaults to 5000 ms", () => {
  assert.strictEqual(timeoutMs({}), 5000);
});

test("reads LINKCHECK_TIMEOUT_MS and ignores bad values", () => {
  assert.strictEqual(timeoutMs({ LINKCHECK_TIMEOUT_MS: "250" }), 250);
  assert.strictEqual(timeoutMs({ LINKCHECK_TIMEOUT_MS: "abc" }), 5000);
});
J
printf 'node_modules/\ndist/\n.env\n.env.*\n!.env.example\n' > .gitignore
printf '# Optional. Per-link request timeout in milliseconds (default 5000).\nLINKCHECK_TIMEOUT_MS=5000\n' > .env.example
cat > README.md <<'J'
# linkcheck

Reports dead links in a markdown file. Early scaffolding: the checking is not built yet.

## Quickstart

Requires Node 22.18 or newer.

```sh
npm ci
npm test
npm run dev -- --version
```

Configuration is read from the environment; see `.env.example`.

## Commands

| Command | What it does |
| --- | --- |
| `npm test` | run the tests |
| `npm run typecheck` | type-check with tsc |
| `npm run lint` | lint and format check with Biome |
J
cat > AGENTS.md <<'J'
# linkcheck

- Install: `npm ci`
- Test: `npm test`
- Typecheck: `npm run typecheck`
- Lint: `npm run lint`
- Run: `npm run dev -- --version`

CI runs the same four commands on every pull request. Config comes from environment variables listed in `.env.example`; never commit `.env`.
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
