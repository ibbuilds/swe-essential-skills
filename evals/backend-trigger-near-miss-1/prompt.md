---
description: 'Zero-downtime schema change belongs to database.'
tags: [trigger, backend, near-miss]
max_turns: 5
allowed_tools: [Read, Glob, Grep, Skill]
---

We need to add a NOT NULL column with a default to our 80 million row events table in Postgres without taking the site down. How should the migration go?
