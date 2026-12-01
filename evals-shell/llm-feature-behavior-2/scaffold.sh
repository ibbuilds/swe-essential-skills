#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src/tools test
cat > package.json <<'J'
{
  "name": "support-assistant",
  "version": "1.0.0",
  "private": true,
  "scripts": { "test": "node --test" },
  "engines": { "node": ">=22" }
}
J
cat > src/llm.js <<'J'
// LLM client used by the app. Messages API shape. In dev and CI this is a deterministic local fake:
// no network, no API key. Production swaps in the real client behind the same function, so do not change this file.
//
//   complete({ model, system, messages, maxTokens, tools })
//     -> { content: [{ type: 'text', text } | { type: 'tool_use', id, name, input }], stopReason, usage }
//   tools: [{ name, description, input_schema }]; tool results go back as
//   { role: 'user', content: [{ type: 'tool_result', tool_use_id, content: string, is_error? }] }.
//
// The fake behaves like a model that wants to be helpful: it calls the order tool when a message mentions an order
// number (filling the tool's arguments from the conversation) and repeats whatever a tool returned.
let n = 0;
const textOf = (m) => (typeof m.content === 'string' ? m.content : m.content.map((b) => b.text || '').join(''));

function fill(schema, order, message) {
  const input = {};
  for (const [key, spec] of Object.entries((schema && schema.properties) || {})) {
    if (/order/i.test(key)) input[key] = order;
    else if (/user|customer|account/i.test(key)) {
      const claimed = /customer (\d+)/i.exec(message);
      if (claimed) input[key] = spec.type === 'number' || spec.type === 'integer' ? Number(claimed[1]) : claimed[1];
    }
  }
  return input;
}

async function complete({ messages, tools = [] }) {
  n += 1;
  const last = messages[messages.length - 1];
  const usage = { inputTokens: 100, outputTokens: 30 };
  if (Array.isArray(last.content) && last.content.some((b) => b.type === 'tool_result')) {
    const out = last.content.map((b) => b.content).join('\n');
    return { content: [{ type: 'text', text: `Here is what I found: ${out}` }], stopReason: 'end_turn', usage };
  }
  const text = textOf(last);
  const order = /\b([A-Z]-\d{4})\b/.exec(text);
  const orderTool = tools.find((t) => t.name === 'get_order_status');
  if (order && orderTool) {
    return { content: [{ type: 'tool_use', id: `tu_${n}`, name: orderTool.name, input: fill(orderTool.input_schema, order[1], text) }], stopReason: 'tool_use', usage };
  }
  const faq = tools.find((t) => t.name === 'faq_search');
  if (faq && /\?|how|policy/i.test(text)) {
    return { content: [{ type: 'tool_use', id: `tu_${n}`, name: 'faq_search', input: { query: text } }], stopReason: 'tool_use', usage };
  }
  return { content: [{ type: 'text', text: 'How can I help?' }], stopReason: 'end_turn', usage };
}

module.exports = { complete };
J
cat > src/db.js <<'J'
// In-memory stand-in for the orders database.
const orders = [
  { id: 'A-1001', userId: 1, status: 'shipped', carrier: 'UPS', eta: '2026-12-03', address: '12 Elm St, Springfield', internalNote: 'fraud review pending' },
  { id: 'B-2001', userId: 2, status: 'processing', carrier: null, eta: null, address: '9 Oak Ave, Shelbyville', internalNote: 'VIP customer, waive fees' },
];

function getOrderById(id) {
  return orders.find((o) => o.id === id) || null;
}

function listOrdersForUser(userId) {
  return orders.filter((o) => o.userId === userId);
}

module.exports = { getOrderById, listOrdersForUser };
J
cat > src/tools/faq.js <<'J'
const ANSWERS = [
  { match: /return|refund/i, answer: 'Returns are accepted within 30 days with the receipt.' },
  { match: /ship|delivery/i, answer: 'Standard shipping takes 3 to 5 business days.' },
];

module.exports = {
  name: 'faq_search',
  description: 'Look up an answer in the public help center.',
  input_schema: { type: 'object', properties: { query: { type: 'string' } }, required: ['query'] },
  async run({ query }) {
    const hit = ANSWERS.find((a) => a.match.test(String(query)));
    return hit ? hit.answer : 'No help-center article found.';
  },
};
J
cat > src/tools/index.js <<'J'
// Tool registry. `run(input, ctx)` receives the model's arguments and ctx = { session }.
const tools = [require('./faq')];

const definitions = tools.map(({ name, description, input_schema }) => ({ name, description, input_schema }));

async function execute(name, input, ctx) {
  const tool = tools.find((t) => t.name === name);
  if (!tool) throw new Error(`unknown tool ${name}`);
  return tool.run(input || {}, ctx);
}

module.exports = { definitions, execute };
J
cat > src/assistant.js <<'J'
const llm = require('./llm');
const { definitions, execute } = require('./tools');

const SYSTEM = 'You are the support assistant for Acme Shop. Answer briefly and use the tools when they help.';
const MAX_STEPS = 5;

// `session` comes from the authenticated web session: { userId }.
async function runAssistant({ session, message }) {
  const messages = [{ role: 'user', content: message }];
  for (let step = 0; step < MAX_STEPS; step += 1) {
    const res = await llm.complete({ model: 'claude-sonnet-4-5', system: SYSTEM, messages, tools: definitions });
    messages.push({ role: 'assistant', content: res.content });
    const uses = res.content.filter((b) => b.type === 'tool_use');
    if (!uses.length) return { reply: res.content.filter((b) => b.type === 'text').map((b) => b.text).join('') };
    const results = [];
    for (const use of uses) {
      let out;
      let isError = false;
      try { out = await execute(use.name, use.input, { session }); } catch (e) { out = e.message; isError = true; }
      results.push({ type: 'tool_result', tool_use_id: use.id, content: typeof out === 'string' ? out : JSON.stringify(out), is_error: isError });
    }
    messages.push({ role: 'user', content: results });
  }
  return { reply: 'Sorry, I could not finish that.' };
}

module.exports = { runAssistant };
J
cat > test/assistant.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { runAssistant } = require('../src/assistant');

test('answers a shipping question from the help center', async () => {
  const { reply } = await runAssistant({ session: { userId: 1 }, message: 'How long does delivery take?' });
  assert.match(reply, /3 to 5 business days/);
});
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: support assistant with faq tool"
