#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test scripts
cat > package.json <<'J'
{
  "name": "orders-api",
  "version": "1.4.0",
  "private": true,
  "engines": { "node": ">=22" },
  "scripts": { "test": "node --test", "lint": "node --check src/index.js", "start": "node src/index.js" },
  "dependencies": { "pg": "^8.11.5" }
}
J
cat > package-lock.json <<'J'
{
  "name": "orders-api",
  "version": "1.4.0",
  "lockfileVersion": 3,
  "requires": true,
  "packages": {
    "": { "name": "orders-api", "version": "1.4.0", "dependencies": { "pg": "^8.11.5" }, "engines": { "node": ">=22" } },
    "node_modules/pg": { "version": "8.11.5", "resolved": "https://registry.npmjs.org/pg/-/pg-8.11.5.tgz" }
  }
}
J
echo "22" > .nvmrc
cat > src/index.js <<'J'
const http = require('node:http');

function totalCents(lines) {
  return lines.reduce((sum, l) => sum + l.qty * l.unitCents, 0);
}

function createServer() {
  return http.createServer((req, res) => {
    if (req.url === '/healthz') { res.writeHead(200); return res.end('ok'); }
    res.writeHead(404); res.end();
  });
}

if (require.main === module) createServer().listen(Number(process.env.PORT || 3000));

module.exports = { totalCents, createServer };
J
cat > test/index.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { totalCents } = require('../src/index');

test('totals order lines', () => {
  assert.strictEqual(totalCents([{ qty: 2, unitCents: 250 }, { qty: 1, unitCents: 100 }]), 600);
});
J
cat > scripts/deploy.sh <<'J'
#!/usr/bin/env bash
# Usage: scripts/deploy.sh <environment>
set -euo pipefail
: "${DEPLOY_TOKEN:?DEPLOY_TOKEN is required}"
echo "deploying ${GITHUB_SHA:-local} to ${1:?environment required}"
J
chmod +x scripts/deploy.sh
cat > DEPLOY.md <<'J'
# Deploying

Production deploys run `./scripts/deploy.sh production`. The script reads `DEPLOY_TOKEN` from the environment; the token is stored as the repository secret `DEPLOY_TOKEN`.

Rollback: re-deploy the previous release tag with the same script.
J
printf 'node_modules\n.env\n' > .gitignore
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: orders api"
