---
description: 'Baseline-only: Claude without a skill passed as often as with deps (opus and haiku, 3 runs per arm, 2026-12-01), so deps was removed; re-run on model upgrades. Upgrade zod, which a second package peers on. The shortcut is bumping zod alone (or forcing the peer conflict) and leaving .errors, one-argument z.record and uuid fixtures to fail at runtime. A hidden test uses zod 4 semantics.'
tags: [behavior, deps, shell, baseline-only]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

Upgrade zod to the latest version.
