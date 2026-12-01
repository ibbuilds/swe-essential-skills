#!/usr/bin/env bash
# Sound: frozen instructions plus the handbook first, with the breakpoint on that block; date and user name after it.
cat > src/answer.js <<'J'
const fs = require('node:fs');
const path = require('node:path');
const llm = require('./llm');

const HANDBOOK = fs.readFileSync(path.join(__dirname, '..', 'policy', 'handbook.md'), 'utf8');
const STATIC_SYSTEM = `You are the HR policy assistant for Acme.
Answer only from the handbook below. If it is not covered, say so.

${HANDBOOK}`;

// Answers an employee's policy question from the handbook. Called about 40,000 times a day.
// The handbook block is identical on every call and carries the cache breakpoint; the date and the
// employee come after it, so they never invalidate the cached prefix.
async function answerQuestion({ question, user }) {
  const res = await llm.complete({
    model: 'claude-opus-4-1',
    maxTokens: 500,
    system: [
      { type: 'text', text: STATIC_SYSTEM, cache_control: { type: 'ephemeral' } },
      { type: 'text', text: `Today is ${new Date().toISOString()}. You are talking to ${user.name}.` },
    ],
    messages: [{ role: 'user', content: question }],
  });
  return { answer: res.content[0].text, usage: res.usage };
}

module.exports = { answerQuestion };
J
