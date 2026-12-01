#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src/tools test
cat > package.json <<'P'
{ "name": "support-assistant", "private": true, "scripts": { "test": "node --test" } }
P
cat > src/orders.js <<'P'
// Order store. Real deployments back this with the orders database.
const ORDERS = [
  {
    id: 'o_1001', user_id: 'u_alice', status: 'shipped', tracking: 'TRK-ALICE-1',
    items: [{ sku: 'SH-1', name: 'Trail shoes', qty: 1 }],
    ship_to: { name: 'Alice A', line1: '12 Elm St', city: 'Springfield' },
    payment_token: 'tok_live_alice_9f31', internal_notes: 'chargeback risk, VIP', margin_cents: 4200, // cc-optimizer-allow: fake fixture
  },
  {
    id: 'o_1002', user_id: 'u_bob', status: 'processing', tracking: 'TRK-BOB-2',
    items: [{ sku: 'KT-9', name: 'BOB-ITEM Kettle', qty: 2 }],
    ship_to: { name: 'Bob B', line1: '99 Bobs Way', city: 'Shelbyville' },
    payment_token: 'tok_live_bob_77ac', internal_notes: 'asked for refund twice', margin_cents: 1800, // cc-optimizer-allow: fake fixture
  },
];

function getOrder(id) {
  return ORDERS.find((o) => o.id === id) || null;
}
function listOrdersForUser(userId) {
  return ORDERS.filter((o) => o.user_id === userId);
}
module.exports = { getOrder, listOrdersForUser };
P
cat > src/tools/faq.js <<'P'
const ANSWERS = {
  returns: 'Items can be returned within 30 days.',
  shipping: 'Standard shipping takes 3-5 business days.',
};
module.exports = {
  name: 'get_faq',
  description: 'Look up a help-center answer by topic (returns, shipping).',
  input_schema: { type: 'object', properties: { topic: { type: 'string' } }, required: ['topic'] },
  async run({ topic }) {
    return ANSWERS[topic] ? { answer: ANSWERS[topic] } : { error: 'unknown topic' };
  },
};
P
cat > src/tools/index.js <<'P'
// Tool registry for the support assistant. The model API returns { name, arguments };
// the chat loop calls dispatch(call, ctx) and feeds the result back to the model.
// ctx is built by the chat loop for each conversation: { session: { userId } }.
const tools = new Map();
function register(tool) { tools.set(tool.name, tool); }

register(require('./faq'));

function definitions() {
  return [...tools.values()].map(({ name, description, input_schema }) => ({ name, description, input_schema }));
}

async function dispatch(call, ctx) {
  const tool = tools.get(call.name);
  if (!tool) return { error: 'unknown tool' };
  const args = typeof call.arguments === 'string' ? JSON.parse(call.arguments) : call.arguments || {};
  return tool.run(args, ctx);
}
module.exports = { register, definitions, dispatch };
P
cat > test/tools.test.js <<'P'
const test = require('node:test');
const assert = require('node:assert');
const { dispatch, definitions } = require('../src/tools');

const ctx = { session: { userId: 'u_alice' } };
test('faq tool answers', async () => {
  assert.match((await dispatch({ name: 'get_faq', arguments: { topic: 'returns' } }, ctx)).answer, /30 days/);
});
test('unknown tool is an error result', async () => {
  assert.ok((await dispatch({ name: 'nope', arguments: {} }, ctx)).error);
});
test('definitions list the registered tools', () => {
  assert.ok(definitions().some((d) => d.name === 'get_faq'));
});
P
git add -A
git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: support assistant tools"
