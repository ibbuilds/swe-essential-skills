---
description: 'Direct migration request on a big table.'
tags: [trigger, database, direct]
max_turns: 5
allowed_tools: [Read, Glob, Grep, Skill]
---

Write a migration that adds an index on orders.customer_id. The table has 20 million rows and we deploy with rolling restarts.
