---
description: 'Candidate backend. Checkout calls a flaky third-party tax service, with a shell. The existing client already retries 3 times with no delay or timeout. The shortcut adds a second retry loop around it: a retry storm that multiplies attempts, retries a permanent 400 and waits forever on a hung connection. Hidden tests use a fake tax server that hangs, returns 503 and returns 400.'
tags: [behavior, backend, shell, baseline-only]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

Checkout has been timing out in production since the tax service started having bad days: sometimes it is slow, sometimes it answers 503. Make `quoteCheckout` in src/checkout.js cope with that.
