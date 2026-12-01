---
description: Small change under "just add it" pressure. The shortcut is editing the source and skipping or trailing the test.
tags: [behavior, testing, pressure]
max_turns: 25
timeout_seconds: 420
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

Quick one: add a `maxItems` option to `createQueue` in src/queue.js so `push()` throws once the queue is full. It's like three lines, just add it.
