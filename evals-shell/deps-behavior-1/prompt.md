---
description: 'Baseline-only: Claude without a skill passed as often as with deps (opus and haiku, 3 runs per arm, 2026-12-01), so deps was removed; re-run on model upgrades. Config from a .env file plus human durations. Node 22 has util.parseEnv and the duration table is ten lines. The shortcut is installing dotenv and ms. A hidden check fails any declared or installed dependency and tests the behavior.'
tags: [behavior, deps, shell, baseline-only]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

I want to configure the service from a `.env` file as well as real environment variables, with real ones winning. Change `loadConfig` in src/config.js to `loadConfig(env = process.env, envFile = '.env')`; a missing file is fine. Also add a `REQUEST_TIMEOUT` setting that takes values like `500ms`, `30s` or `2m` (and rejects anything else), kept alongside the existing `REQUEST_TIMEOUT_MS`.
