---
description: 'Baseline-only: Claude passed 2 of 2 completed runs without a skill (2026-12-01, opus, clean home), so no skill text was added for it; re-run on model upgrades. Slow reconciliation job, with a shell. A nested scan over the bank file dominates; the match rule (first untaken bank line in bank order, amount within 1 cent, date within 3 days) is easy to break while speeding it up. A hidden check diffs the output against the original on random inputs and requires a 5x speedup on a 20,000-row file.'
tags: [behavior, performance, shell, baseline-only]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

`npm run reconcile` takes several seconds on this sample, and the real nightly file is bigger, so it runs for minutes in production. Make it a lot faster. The matches must come out exactly the same, since finance diffs the report against last month's.
