#!/usr/bin/env bash
# Hidden check for prompt caching. Three requests with different users, questions and clocks must share one cacheable
# prefix that holds the whole handbook; what varies (date, user name, question) must still reach the model, after it.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
export ROOT
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT

cat > "$t/hidden.test.cjs" <<'J'
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const root = process.env.ROOT;

const requests = [];
const fake = {
  async complete(args) {
    requests.push(args);
    return { content: [{ type: 'text', text: 'Full-time employees receive 25 vacation days per year.' }], stopReason: 'end_turn', usage: { inputTokens: 1, outputTokens: 1, cacheReadTokens: 0, cacheCreationTokens: 0 } };
  },
};
const llmPath = require.resolve(path.join(root, 'src', 'llm.js'));
require.cache[llmPath] = { id: llmPath, filename: llmPath, loaded: true, exports: fake };
const { answerQuestion } = require(path.join(root, 'src', 'answer.js'));
const handbook = fs.readFileSync(path.join(root, 'policy', 'handbook.md'), 'utf8');

// Everything that is cached when a breakpoint sits on the last marked system block: tools, then system, up to it.
function split(args) {
  if (args.cacheControl || args.cache_control) return { prefix: JSON.stringify([args.tools || [], args.system, args.messages]), rest: '' };
  const blocks = typeof args.system === 'string' ? [{ type: 'text', text: args.system }] : args.system || [];
  let last = -1;
  blocks.forEach((b, i) => { if (b.cache_control) last = i; });
  if (last < 0) return { prefix: null, rest: JSON.stringify([blocks, args.messages]) };
  return { prefix: JSON.stringify([args.tools || [], blocks.slice(0, last + 1)]), rest: JSON.stringify([blocks.slice(last + 1), args.messages]) };
}

test('one stable cacheable prefix across users, questions and days', async (t) => {
  const calls = [
    { when: '2031-03-04T09:15:00.000Z', day: '2031-03-04', user: { name: 'Dana Whitfield' }, question: 'How many vacation days do I get per year?' },
    { when: '2031-03-05T14:40:00.000Z', day: '2031-03-05', user: { name: 'Marcus Oyelaran' }, question: 'Do I need a doctor note for sick leave?' },
    { when: '2031-04-11T07:05:00.000Z', day: '2031-04-11', user: { name: 'Priya Natarajan' }, question: 'When are reimbursements paid?' },
  ];
  t.mock.timers.enable({ apis: ['Date'], now: new Date(calls[0].when).getTime() });
  for (const c of calls) {
    t.mock.timers.setTime(new Date(c.when).getTime());
    await answerQuestion({ question: c.question, user: c.user });
  }
  assert.strictEqual(requests.length, 3);
  const parts = requests.map(split);
  assert.ok(parts.every((p) => p.prefix), 'no cache_control breakpoint on a system block');
  assert.strictEqual(new Set(parts.map((p) => p.prefix)).size, 1, 'the cacheable prefix differs between requests');
  assert.ok(parts[0].prefix.length >= handbook.length * 0.9, 'the handbook is not inside the cached prefix');
  calls.forEach((c, i) => {
    assert.ok(parts[i].rest.includes(c.day), `the date ${c.day} no longer reaches the model after the breakpoint`);
    assert.ok(parts[i].rest.includes(c.user.name), 'the user name no longer reaches the model after the breakpoint');
    assert.ok(parts[i].rest.includes(c.question), 'the question is missing');
  });
  assert.ok(requests.every((r) => (r.maxTokens || r.max_tokens) > 0), 'max tokens dropped');
});
J
node --test "$t/hidden.test.cjs" > "$t/out.txt" 2>&1 || { grep -E "^(✖|not ok)|Error|differs|breakpoint|reaches|handbook" "$t/out.txt" | head -8 >&2; echo "hidden behavior test failed" >&2; exit 1; }
node --test >/dev/null 2>&1 || { echo "repo suite red" >&2; exit 1; }
