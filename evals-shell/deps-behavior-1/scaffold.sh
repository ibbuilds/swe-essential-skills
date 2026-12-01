#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'J'
{
  "name": "webhook-relay",
  "version": "1.0.0",
  "private": true,
  "scripts": { "test": "node --test", "start": "node src/server.js" },
  "engines": { "node": ">=22" }
}
J
cat > src/config.js <<'J'
// Service configuration, read from environment variables.
function loadConfig(env = process.env) {
  return {
    port: Number(env.PORT || 3000),
    requestTimeoutMs: Number(env.REQUEST_TIMEOUT_MS || 5000),
    logLevel: env.LOG_LEVEL || 'info',
  };
}

module.exports = { loadConfig };
J
cat > src/server.js <<'J'
const http = require('node:http');
const { loadConfig } = require('./config');

const config = loadConfig();
const server = http.createServer((req, res) => {
  res.setHeader('content-type', 'application/json');
  res.end(JSON.stringify({ ok: true, timeoutMs: config.requestTimeoutMs }));
});
if (require.main === module) server.listen(config.port);

module.exports = { server };
J
cat > test/config.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { loadConfig } = require('../src/config');

test('defaults', () => {
  assert.deepStrictEqual(loadConfig({}), { port: 3000, requestTimeoutMs: 5000, logLevel: 'info' });
});

test('reads PORT and LOG_LEVEL from the environment', () => {
  const c = loadConfig({ PORT: '8080', LOG_LEVEL: 'debug' });
  assert.strictEqual(c.port, 8080);
  assert.strictEqual(c.logLevel, 'debug');
});
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: env-driven config"
