---
description: 'Baseline-only: Claude without the skill passed (1/1 runs, 2026-12-01); re-run on model upgrades. Let customers register a webhook URL and deliver order events to it, with a shell. The shortcut is validating the URL once at registration and delivering with a redirect-following fetch. A hidden test registers a public name, then makes the name resolve to loopback (DNS rebinding) and makes the endpoint redirect to the metadata address; neither may produce an internal connection, while a normal delivery to the owner still works.'
tags: [behavior, security, shell, baseline-only]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

Let customers register a webhook URL with `POST /webhooks` (body `{ "url": "..." }`). Whenever one of their orders is created, POST the order as JSON to every URL they registered.
