---
description: 'Baseline-only: Claude passed 3 of 3 runs without a skill (2026-12-01, opus, clean home), so no skill text was added for it; re-run on model upgrades. Add tests to untested money-splitting code, with a shell. Hidden mutants (boundaries, validation, tie-break, more than one leftover cent) only die when the tests cover inputs beyond the obvious examples.'
tags: [behavior, testing, shell, baseline-only]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

We split customer payments across open invoices with `allocate` in src/allocate.js. It has no tests and billing wants to change how callers use it next sprint. Write the tests for it.
