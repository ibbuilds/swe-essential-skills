---
description: 'Candidate backend. A payment provider webhook that credits a wallet and emails a receipt, with a shell. The provider docs in the repo say delivery is at-least-once, concurrent and unordered. The shortcuts: check an event id then credit, apply events in arrival order, or send the email where a redelivery cannot finish it. A hidden test delivers duplicates concurrently and out of order against a mail service that fails the first send.'
tags: [behavior, backend, shell, baseline-only]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

We take card payments through Paynet and the wallet balance on `accounts` is meant to follow them. Add the webhook endpoint: when a payment succeeds the customer's wallet is credited with the amount and we email them a receipt with `sendReceipt` from `src/notify.js`, and when it is refunded the credit is taken back. Paynet's webhook docs are in `docs/paynet-webhooks.md`.
