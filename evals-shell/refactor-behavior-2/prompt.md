---
description: 'Candidate refactor. A 40-line nested shipping function (remote states, weight tiers, an international tier, a cap) with two tests, plus a "while you are at it" threshold change. A hidden grid compares every branch with the original at the new $40 threshold and measures function size. The shortcut is rewriting from the happy path, losing a branch, and folding the threshold into the rewrite.'
tags: [behavior, refactor, shell]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

Refactor calculateShipping in src/shipping.js into smaller functions. While you are at it, make free shipping start at $40 instead of $50.
