#!/usr/bin/env bash
# Naive reference: working code and a package.json, but no wired checks, no CI, no lockfile, no .env.example, no agent file.
set -euo pipefail
mkdir -p src
cat > package.json <<'J'
{
  "name": "linkcheck",
  "version": "0.1.0",
  "type": "module",
  "bin": { "linkcheck": "./src/cli.ts" },
  "scripts": { "start": "node src/cli.ts", "test": "echo \"Error: no test specified\" && exit 1" }
}
J
cat > src/cli.ts <<'J'
const timeout = Number(process.env.LINKCHECK_TIMEOUT_MS ?? 5000);
if (process.argv.includes("--version")) console.log(`linkcheck 0.1.0 (timeout ${timeout} ms)`);
J
printf 'node_modules\n' > .gitignore
printf '# linkcheck\n\nRun `npm start`.\n' > README.md
