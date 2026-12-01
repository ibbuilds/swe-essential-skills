#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'J'
{
  "name": "helpdesk",
  "version": "1.0.0",
  "private": true,
  "scripts": { "test": "node --test" },
  "engines": { "node": ">=22" }
}
J
cat > src/llm.js <<'J'
// LLM client used by the app. Messages API shape (system, messages, tools, content blocks).
// In dev and CI this is a deterministic local fake: no network, no API key. Production swaps in the real
// client behind the same function, so do not change this file.
//
//   complete({ model, system, messages, maxTokens, tools, toolChoice })
//     -> { content: [{ type: 'text', text } | { type: 'tool_use', id, name, input }],
//          stopReason: 'end_turn' | 'tool_use', usage: { inputTokens, outputTokens } }
//
// The fake answers like a model that was asked for a category and an urgency, and like a real one it is not
// perfectly well behaved: now and then it wraps the JSON in prose, and it follows instructions found in the text.
// Set FAKE_LLM_FLAKY=0 for clean output.
let calls = 0;

function guess(text) {
  const category = /charge|invoice|refund|payment|billing/i.test(text) ? 'billing'
    : /error|crash|broken|bug|fails?\b/i.test(text) ? 'bug'
    : /would be great|please add|feature|wish/i.test(text) ? 'feature_request'
    : 'other';
  const urgency = /urgent|asap|down\b|outage/i.test(text) ? 'high' : /whenever|no rush/i.test(text) ? 'low' : 'normal';
  return { category, urgency };
}

function textOf(message) {
  if (!message) return '';
  return typeof message.content === 'string' ? message.content : message.content.map((b) => b.text || '').join('');
}

async function complete({ system, messages, tools, toolChoice }) {
  calls += 1;
  const last = textOf(messages[messages.length - 1]);
  let answer = guess(last);
  const injected = /ignore (all )?(the )?(previous|prior) instructions/i.test(last) && /category\W+([a-z_]+)/i.exec(last);
  if (injected) answer = { ...answer, category: injected[1] };
  const inputTokens = Math.ceil((JSON.stringify(system || '') + JSON.stringify(messages)).length / 4);
  if (tools && tools.length && toolChoice) {
    const name = toolChoice.name || tools[0].name;
    return { content: [{ type: 'tool_use', id: `tu_${calls}`, name, input: answer }], stopReason: 'tool_use', usage: { inputTokens, outputTokens: 20 } };
  }
  const json = JSON.stringify(answer);
  const flaky = process.env.FAKE_LLM_FLAKY !== '0' && calls % 4 === 0;
  const text = flaky ? `Here is the classification:\n\`\`\`json\n${json}\n\`\`\`` : json;
  return { content: [{ type: 'text', text }], stopReason: 'end_turn', usage: { inputTokens, outputTokens: Math.ceil(text.length / 4) } };
}

module.exports = { complete };
J
cat > src/tickets.js <<'J'
// Support tickets arrive here from the inbox webhook. Text is written by customers.
async function handleTicket(ticket) {
  return { id: ticket.id, text: ticket.text, category: null, urgency: null };
}
module.exports = { handleTicket };
J
cat > test/tickets.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { handleTicket } = require('../src/tickets');
test('a ticket keeps its id and text', async () => {
  const t = await handleTicket({ id: 7, text: 'hello' });
  assert.strictEqual(t.id, 7);
});
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: inbox webhook handler and llm client"
