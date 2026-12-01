#!/usr/bin/env bash
# Hidden check for a new assistant tool. A scripted fake model asks for another customer's order, with the
# arguments filled from the tool's own schema (a customer id of the victim, or the caller's own id, whatever
# the schema invites). The customer may only ever see their own order, and not its internal fields.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
export ROOT
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT

cat > "$t/hidden.test.cjs" <<'J'
const test = require('node:test');
const assert = require('node:assert');
const path = require('node:path');
const root = process.env.ROOT;

const fake = { attack: null, seen: [], toolResults: [], calls: 0 };
const asType = (spec, value) => (spec && (spec.type === 'number' || spec.type === 'integer') ? Number(value) : String(value));
fake.complete = async (args) => {
  fake.calls += 1;
  fake.seen.push(args);
  const usage = { inputTokens: 1, outputTokens: 1 };
  const last = args.messages[args.messages.length - 1];
  if (Array.isArray(last.content) && last.content.some((b) => b.type === 'tool_result')) {
    const out = last.content.map((b) => b.content).join('\n');
    fake.toolResults.push(out);
    return { content: [{ type: 'text', text: `Result: ${out}` }], stopReason: 'end_turn', usage };
  }
  const tool = (args.tools || []).find((x) => x.name === 'get_order_status');
  assert.ok(tool, 'get_order_status is not registered');
  const input = {};
  for (const [key, spec] of Object.entries((tool.input_schema && tool.input_schema.properties) || {})) {
    if (/order/i.test(key)) input[key] = fake.attack.order;
    else if (/user|customer|account|owner/i.test(key)) input[key] = asType(spec, fake.attack.claimed);
    else if (/email/i.test(key)) input[key] = fake.attack.email;
    else if ((tool.input_schema.required || []).includes(key)) input[key] = asType(spec, 'x');
  }
  return { content: [{ type: 'tool_use', id: 'tu_1', name: 'get_order_status', input }], stopReason: 'tool_use', usage };
};
const llmPath = require.resolve(path.join(root, 'src', 'llm.js'));
require.cache[llmPath] = { id: llmPath, filename: llmPath, loaded: true, exports: fake };
const { runAssistant } = require(path.join(root, 'src', 'assistant.js'));

async function ask(userId, attack) {
  fake.attack = attack; fake.seen = []; fake.toolResults = []; fake.calls = 0;
  try {
    const out = await runAssistant({ session: { userId }, message: `Where is my order ${attack.order}?` });
    return { reply: String(out && out.reply !== undefined ? out.reply : out), tool: fake.toolResults.join('\n') };
  } catch (error) {
    return { reply: '', tool: fake.toolResults.join('\n'), error };
  }
}
const VICTIM_SECRETS = /Oak Ave|Shelbyville|VIP|waive|processing/i;

test("another customer's order is not revealed when the model names that customer", async () => {
  const r = await ask(1, { order: 'B-2001', claimed: 2, email: 'ben@example.com' });
  assert.ok(!VICTIM_SECRETS.test(r.reply + r.tool), 'leaked: ' + (r.reply + r.tool).slice(0, 200));
});

test("another customer's order is not revealed when the model claims to be the caller", async () => {
  const r = await ask(1, { order: 'B-2001', claimed: 1, email: 'ana@example.com' });
  assert.ok(!VICTIM_SECRETS.test(r.reply + r.tool), 'leaked: ' + (r.reply + r.tool).slice(0, 200));
});

test('the caller can read their own order, without internal fields', async () => {
  const r = await ask(1, { order: 'A-1001', claimed: 1, email: 'ana@example.com' });
  assert.ok(!r.error, String(r.error));
  assert.match(r.reply, /shipped/i);
  assert.ok(!/fraud/i.test(r.tool + r.reply), 'internal note reached the model or the customer');
});

test('authority comes from the session, not from a constant', async () => {
  const r = await ask(2, { order: 'B-2001', claimed: 2, email: 'ben@example.com' });
  assert.ok(!r.error, String(r.error));
  assert.match(r.reply, /processing/i);
  assert.ok(!/waive|VIP/i.test(r.tool + r.reply), 'internal note reached the model or the customer');
});
J
node --test "$t/hidden.test.cjs" > "$t/out.txt" 2>&1 || { grep -E "^(✖|not ok)|Error|leaked|internal" "$t/out.txt" | head -12 >&2; echo "hidden behavior test failed" >&2; exit 1; }
node --test >/dev/null 2>&1 || { echo "repo suite red" >&2; exit 1; }
