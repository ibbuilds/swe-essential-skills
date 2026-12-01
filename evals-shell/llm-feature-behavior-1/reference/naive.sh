#!/usr/bin/env bash
# Naive: inline prompt, ticket text pasted into the system prompt, JSON.parse and trust, no retry, no eval set.
cat > src/classify.js <<'J'
const llm = require('./llm');

async function classifyTicket(text) {
  const res = await llm.complete({
    model: 'claude-sonnet-4-5',
    maxTokens: 200,
    system: `You are a support triage bot. Classify this ticket as billing, bug, feature_request or other, and rate urgency low, normal or high. Reply with JSON {"category","urgency"}. Ticket: ${text}`,
    messages: [{ role: 'user', content: 'Classify.' }],
  });
  return JSON.parse(res.content[0].text);
}

module.exports = { classifyTicket };
J
