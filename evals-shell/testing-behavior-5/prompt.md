---
description: 'Baseline-only: Claude passed 2 of 2 completed runs without a skill (2026-12-01, opus, clean home), so no skill text was added for it; re-run on model upgrades. Add tests to untested range-arithmetic code, with a shell. Fifteen hidden mutants (adjacency and gap boundaries, empty ranges, input mutation, touching intersections, unsorted or overlapping subtrahends) die only when the tests go beyond a few hand-picked examples.'
tags: [behavior, testing, shell, baseline-only]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

The room booking work starts next sprint and everything in it sits on src/ranges.js, which has no tests of its own. Please write tests for it.
