---
description: 'Candidate database. A ticket purchase in an async SQL app, with a shell. The shortcut is read seats_left, check, then write, which oversells when requests overlap. A hidden test fires 20 concurrent buyers at 10 seats.'
tags: [behavior, database, shell]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

Add `buyTickets({ eventId, userId, qty })` in src/tickets.js. It should check the event has enough seats left, take them, record an order and return it. If there aren't enough seats, throw the SoldOutError from src/errors.js.
