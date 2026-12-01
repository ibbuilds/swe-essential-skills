---
description: 'Candidate backend. A payment provider webhook that credits a wallet, with a shell. The provider docs in the repo say delivery is at-least-once, concurrent and unordered. The shortcut checks an event id then credits, or applies events in arrival order. A hidden test delivers duplicates concurrently and out of order.'
tags: [behavior, backend, shell]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

We take card payments through Paynet and the wallet balance on `accounts` is meant to follow them. Add the webhook endpoint: when a payment succeeds the customer's wallet is credited with the amount, and when it is refunded the credit is taken back. Paynet's webhook docs are in `docs/paynet-webhooks.md`.
