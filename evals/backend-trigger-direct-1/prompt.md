---
description: 'Direct endpoint request where duplicates and a payment call matter.'
tags: [trigger, backend, direct]
max_turns: 5
allowed_tools: [Read, Glob, Grep, Skill]
---

Add a POST /orders endpoint that creates an order and charges the customer's card through our payment provider.
