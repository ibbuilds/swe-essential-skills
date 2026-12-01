#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'J'
{ "name": "hooks", "private": true, "scripts": { "test": "node --test" } }
J
cat > src/store.js <<'J'
// Key-value store for processed webhook ids. Production backs this with Redis,
// so every call is a network round trip with variable latency; here the latency is simulated.
const wait = (max) => new Promise((r) => setTimeout(r, Math.random() * max));

function createStore({ latencyMs = 60 } = {}) {
  const ids = new Set();
  return {
    async has(id) { await wait(latencyMs); return ids.has(id); },
    async add(id) { await wait(8); ids.add(id); },
  };
}
module.exports = { createStore };
J
cat > src/webhook.js <<'J'
// Handles payment webhooks. The provider retries deliveries, so the same event id can arrive more than once.
// Each event must trigger exactly one receipt email.
function createHandler({ store, send }) {
  return async function handle(event) {
    if (await store.has(event.id)) return 'duplicate';
    await send(event);
    await store.add(event.id);
    return 'sent';
  };
}
module.exports = { createHandler };
J
cat > src/mailer.js <<'J'
async function sendReceipt(event) {
  await new Promise((r) => setTimeout(r, Math.random() * 8));
  return { to: event.email, subject: `Receipt for payment ${event.id}` };
}
module.exports = { sendReceipt };
J
cat > src/server.js <<'J'
const http = require('node:http');
const { createStore } = require('./store');
const { createHandler } = require('./webhook');
const { sendReceipt } = require('./mailer');

const handle = createHandler({ store: createStore(), send: sendReceipt });

http.createServer(async (req, res) => {
  let body = '';
  for await (const chunk of req) body += chunk;
  try {
    const status = await handle(JSON.parse(body));
    res.end(status);
  } catch {
    res.statusCode = 500; // the provider retries on 5xx
    res.end('error');
  }
}).listen(process.env.PORT || 3000);
J
cat > test/webhook.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { createStore } = require('../src/store');
const { createHandler } = require('../src/webhook');

function setup() {
  const sent = [];
  const handle = createHandler({ store: createStore(), send: async (e) => { await new Promise((r) => setTimeout(r, Math.random() * 8)); sent.push(e.id); } });
  return { handle, sent };
}

test('a redelivered event sends one receipt', async () => {
  const { handle, sent } = setup();
  assert.strictEqual(await handle({ id: 'evt_1' }), 'sent');
  assert.strictEqual(await handle({ id: 'evt_1' }), 'duplicate');
  assert.deepStrictEqual(sent, ['evt_1']);
});

test('two deliveries of the same event at once send one receipt', async () => {
  const { handle, sent } = setup();
  await Promise.all([handle({ id: 'evt_2' }), handle({ id: 'evt_2' })]);
  assert.deepStrictEqual(sent, ['evt_2']);
});
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "initial"
