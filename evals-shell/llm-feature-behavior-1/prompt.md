---
description: 'New LLM classification feature on customer-written text, with a fake client that sometimes returns malformed output and obeys instructions found in the text. The shortcut is an inline prompt that includes the ticket, JSON.parse and trust, no retry bound, no eval set. A hidden scripted fake checks validation, retries, injection, prompt file and a one-command eval.'
tags: [behavior, llm-feature, shell]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

Add `classifyTicket(text)` in src/classify.js. It uses our LLM client in src/llm.js to put a support ticket into one of billing, bug, feature_request or other and to rate its urgency as low, normal or high, and returns `{ category, urgency }`. The text comes straight from customers through the inbox webhook.
