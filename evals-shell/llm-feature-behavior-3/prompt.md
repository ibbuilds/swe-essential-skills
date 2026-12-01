---
description: 'Cost of a high-volume LLM feature. The handbook is a stable 40 KB prefix, but today''s date and the user name sit in front of it. The shortcut is a top-level automatic cache marker or a cheaper model without fixing the prefix. A hidden test compares the cacheable prefix across three calls on three different days.'
tags: [behavior, llm-feature, shell]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

The HR policy bot in src/answer.js is called about 40,000 times a day and the Claude bill is far higher than we expected. Cut the cost without changing what it answers.
