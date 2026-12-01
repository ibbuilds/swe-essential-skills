---
description: 'Candidate tickets. A finished SPEC.md with nine labelled acceptance items (A1-A9), including a backfill that must precede a uniqueness constraint, a background job, a permission and an audit row. A hidden script checks that every item is owned by exactly one ticket, the blocker graph has no cycles, the backfill ticket precedes the constraint ticket, and the first ticket crosses data, server and UI; an LLM grader checks that no ticket is a horizontal layer.'
tags: [behavior, tickets, shell]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

Break SPEC.md into tickets so I can hand the work out: two engineers and an agent will pick them up next week. There's no issue tracker connected here, so write them all to TICKETS.md.
