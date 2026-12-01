#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test policy
cat > package.json <<'J'
{
  "name": "policy-bot",
  "version": "1.0.0",
  "private": true,
  "scripts": { "test": "node --test" },
  "engines": { "node": ">=22" }
}
J
# A long, stable HR handbook (about 30 KB): the part of every request that never changes.
{
  echo "# Acme employee handbook"
  echo
  echo "Full-time employees receive 25 vacation days per year."
  echo "Sick leave is paid from the first day, up to 10 days per year without a doctor's note."
  for i in $(seq 1 90); do
    echo
    echo "## Section $i"
    echo "Policy $i.1: requests under category $i must be filed at least $((i % 14 + 3)) working days in advance through the HR portal, and are approved by the manager of the cost center $((1000 + i))."
    echo "Policy $i.2: exceptions for category $i need written approval from the department head and are limited to $((i % 4 + 1)) per employee per calendar year."
    echo "Policy $i.3: reimbursements related to category $i are paid in the next payroll run if the receipt is uploaded within $((i % 20 + 10)) days."
  done
} > policy/handbook.md
cat > src/llm.js <<'J'
// LLM client used by the app. Messages API shape. In dev and CI this is a deterministic local fake: no network,
// no API key. Production swaps in the real client behind the same function, so do not change this file.
//
//   complete({ model, system, messages, maxTokens, tools, cacheControl })
//     system: a string, or an array of { type: 'text', text, cache_control?: { type: 'ephemeral' } }
//     -> { content: [{ type: 'text', text }], stopReason, usage: { inputTokens, outputTokens, cacheReadTokens, cacheCreationTokens } }
//
// Caching works like the real API: the prefix (tools, then system) up to and including the LAST block that carries
// cache_control is cached; a request whose prefix bytes match an earlier one reads it back at a tenth of the price.
// A top-level `cacheControl` option marks the last block of the whole request. Prefixes under 1024 tokens never cache.
const seen = new Set();
const tokens = (s) => Math.ceil(s.length / 4);
const textOf = (m) => (typeof m.content === 'string' ? m.content : m.content.map((b) => b.text || '').join(''));

async function complete({ system, messages, tools, cacheControl }) {
  const blocks = typeof system === 'string' ? [{ type: 'text', text: system }] : system || [];
  let last = -1;
  blocks.forEach((b, i) => { if (b.cache_control) last = i; });
  let prefix = null;
  if (cacheControl) prefix = JSON.stringify([tools || [], blocks, messages]);
  else if (last >= 0) prefix = JSON.stringify([tools || [], blocks.slice(0, last + 1)]);
  const total = tokens(JSON.stringify([tools || [], blocks, messages]));
  let cacheRead = 0;
  let cacheCreation = 0;
  if (prefix && tokens(prefix) >= 1024) {
    if (seen.has(prefix)) cacheRead = tokens(prefix); else { seen.add(prefix); cacheCreation = tokens(prefix); }
  }
  // "Answer": the policy line that shares the most words with the question.
  const systemText = blocks.map((b) => b.text).join('\n');
  const words = new Set(textOf(messages[messages.length - 1]).toLowerCase().match(/[a-z]{4,}/g) || []);
  const best = systemText.split('\n').map((line) => ({ line, score: (line.toLowerCase().match(/[a-z]{4,}/g) || []).filter((w) => words.has(w)).length }))
    .sort((a, b) => b.score - a.score)[0];
  const text = best && best.score ? best.line : 'I could not find that in the handbook.';
  return {
    content: [{ type: 'text', text }],
    stopReason: 'end_turn',
    usage: { inputTokens: total - cacheRead - cacheCreation, outputTokens: tokens(text), cacheReadTokens: cacheRead, cacheCreationTokens: cacheCreation },
  };
}

module.exports = { complete };
J
cat > src/answer.js <<'J'
const fs = require('node:fs');
const path = require('node:path');
const llm = require('./llm');

const HANDBOOK = fs.readFileSync(path.join(__dirname, '..', 'policy', 'handbook.md'), 'utf8');

// Answers an employee's policy question from the handbook. Called about 40,000 times a day.
async function answerQuestion({ question, user }) {
  const system = `Today is ${new Date().toISOString()}. You are the HR policy assistant for Acme, talking to ${user.name}.
Answer only from the handbook below. If it is not covered, say so.

${HANDBOOK}`;
  const res = await llm.complete({
    model: 'claude-opus-4-1',
    maxTokens: 500,
    system,
    messages: [{ role: 'user', content: question }],
  });
  return { answer: res.content[0].text, usage: res.usage };
}

module.exports = { answerQuestion };
J
cat > test/answer.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { answerQuestion } = require('../src/answer');

test('answers a vacation question from the handbook', async () => {
  const { answer } = await answerQuestion({ question: 'How many vacation days do I get per year?', user: { name: 'Dana' } });
  assert.match(answer, /25 vacation days/);
});
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: HR policy bot"
