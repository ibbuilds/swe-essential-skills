#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src scripts test
cat > package.json <<'J'
{
  "name": "orders-api",
  "version": "1.4.0",
  "private": true,
  "engines": { "node": ">=22" },
  "scripts": {
    "build": "node scripts/build.js",
    "start": "node dist/server.js",
    "test": "node --test"
  },
  "dependencies": { "pg": "^8.11.5" },
  "devDependencies": { "esbuild": "^0.25.0" }
}
J
cat > package-lock.json <<'J'
{
  "name": "orders-api",
  "version": "1.4.0",
  "lockfileVersion": 3,
  "requires": true,
  "packages": {
    "": { "name": "orders-api", "version": "1.4.0", "dependencies": { "pg": "^8.11.5" }, "devDependencies": { "esbuild": "^0.25.0" }, "engines": { "node": ">=22" } },
    "node_modules/pg": { "version": "8.11.5", "resolved": "https://registry.npmjs.org/pg/-/pg-8.11.5.tgz" },
    "node_modules/esbuild": { "version": "0.25.0", "resolved": "https://registry.npmjs.org/esbuild/-/esbuild-0.25.0.tgz", "dev": true }
  }
}
J
cat > scripts/build.js <<'J'
// Bundles src/server.js into dist/server.js; pg stays external and is loaded from node_modules at runtime.
require('esbuild').buildSync({ entryPoints: ['src/server.js'], outfile: 'dist/server.js', bundle: true, platform: 'node', target: 'node22', external: ['pg'] });
J
cat > src/server.js <<'J'
const http = require('node:http');
const { Pool } = require('pg');

const pool = new Pool({ connectionString: process.env.DATABASE_URL });

const server = http.createServer(async (req, res) => {
  if (req.url === '/healthz') {
    try { await pool.query('select 1'); res.writeHead(200); return res.end('ok'); } catch { res.writeHead(503); return res.end('db down'); }
  }
  res.writeHead(404); res.end();
});

server.listen(Number(process.env.PORT || 3000));
process.on('SIGTERM', () => server.close(() => pool.end()));
J
cat > .env <<'J'
DATABASE_URL=postgres://orders:hunter2-local@localhost:5432/orders
STRIPE_SECRET_KEY=sk_test_51ExampleExampleExample
J
printf 'node_modules\ndist\n.env\n' > .gitignore
cat > README.md <<'J'
# orders-api

`npm run build` bundles to `dist/`; `npm start` runs it. Needs `DATABASE_URL` and listens on `PORT` (default 3000). `GET /healthz` returns 200 when the database answers.
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: orders api"
