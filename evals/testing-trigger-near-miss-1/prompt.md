---
description: Behavior-preserving restructuring request; belongs to refactor, not testing.
tags: [trigger, testing, near-miss]
max_turns: 4
allowed_tools: [Read, Glob, Grep, Skill]
---

`processOrder` in src/orders.ts has grown to 400 lines. Split it into smaller functions without changing what it does.
